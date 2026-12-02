"""Archive and upload Slangenwissel from the manual TestFlight workflow.

No Fastlane, passwords printed to logs, automatic provisioning, or App Store submission.
Extension targets need a reviewed per-bundle provisioning map before using this script.
"""
import base64
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import secrets
import shutil
import subprocess
import sys
from urllib.request import urlopen

from preflight import ROOT, discover

PROFILE_DIRECTORY = Path.home() / "Library/Developer/Xcode/UserData/Provisioning Profiles"
WWDR_G3_URL = "https://www.apple.com/certificateauthority/AppleWWDRCAG3.cer"
WWDR_G3_SHA256 = "dcf21878c77f4198e4b4614f03d696d89c66c66008d4244e1b99161aac91601f"


def location():
    if not os.environ.get("RUNNER_TEMP"):
        raise ValueError("Release requires an ephemeral GitHub-hosted runner")
    return Path(os.environ["RUNNER_TEMP"]).resolve() / "slangenwissel-signing"


def execute(*command, cwd=ROOT, capture=False, env=None):
    # Never echo arguments: security import receives certificate/keychain passwords.
    return subprocess.run(command, cwd=cwd, check=True, capture_output=capture, env=env)


def material(name, env, folder):
    data = base64.b64decode("".join(os.environ[env].split()), validate=True)
    target = folder / name
    target.write_bytes(data); target.chmod(0o600)
    return target


def cleanup():
    folder = location()
    if not folder.exists():
        return
    state_path = folder / "cleanup.json"
    if state_path.exists():
        state = json.loads(state_path.read_text())
        prior = state.get("keychains", [])
        if prior:
            subprocess.run(["security", "list-keychains", "-d", "user", "-s", *prior], check=False, capture_output=True)
        profile_path = state.get("profile")
        if profile_path:
            profile = Path(profile_path)
            if profile.parent.resolve() != PROFILE_DIRECTORY.resolve():
                raise ValueError("Unexpected profile cleanup location")
            profile.unlink(missing_ok=True)
    subprocess.run(["security", "delete-keychain", str(folder / "build.keychain-db")], check=False, capture_output=True)
    # Verified fixed child of RUNNER_TEMP, never a computed repository path.
    if folder.parent != Path(os.environ["RUNNER_TEMP"]).resolve() or folder.name != "slangenwissel-signing":
        raise ValueError("Unexpected signing cleanup location")
    shutil.rmtree(folder)


def release():
    if os.environ.get("GITHUB_REPOSITORY") != "jeroenfurst/ios-slangensysteem-app" or os.environ.get("GITHUB_REF") != "refs/heads/main":
        raise ValueError("Only the personal repository's main branch may release")
    required = ["APPLE_TEAM_ID", "APP_BUNDLE_IDENTIFIER", "RELEASE_BUILD_NUMBER",
                "APPLE_DISTRIBUTION_P12_BASE64", "APPLE_DISTRIBUTION_P12_PASSWORD",
                "APPLE_PROVISIONING_PROFILE_BASE64", "ASC_PRIVATE_KEY_BASE64", "ASC_KEY_ID", "ASC_ISSUER_ID"]
    missing = [key for key in required if not os.environ.get(key)]
    if missing:
        raise ValueError("Missing release settings: " + ", ".join(missing))
    team, bundle = (os.environ[key] for key in required[:2])
    if bundle.startswith("com.example."):
        raise ValueError("Replace example identifiers before release")
    for key in ["APPLE_TEAM_ID", "APP_BUNDLE_IDENTIFIER", "ASC_KEY_ID", "ASC_ISSUER_ID", "RELEASE_BUILD_NUMBER"]:
        if not re.fullmatch(r"[A-Za-z0-9.-]+", os.environ[key]):
            raise ValueError("Invalid identifier: " + key)
    project = discover()
    if not project:
        raise ValueError("No Xcode project")
    folder = location()
    folder.mkdir(mode=0o700, exist_ok=False)
    state = {}
    state_path = folder / "cleanup.json"
    try:
        print("Checking the App Store provisioning profile.", flush=True)
        cert = material("distribution.p12", "APPLE_DISTRIBUTION_P12_BASE64", folder)
        source_profile = material("distribution.mobileprovision", "APPLE_PROVISIONING_PROFILE_BASE64", folder)
        profile = plistlib.loads(execute("security", "cms", "-D", "-i", str(source_profile), capture=True).stdout)
        entitlements = profile["Entitlements"]
        if team not in profile["TeamIdentifier"] or entitlements.get("application-identifier") != f"{team}.{bundle}":
            raise ValueError("Provisioning profile does not match the personal team and bundle")
        if profile.get("ProvisionedDevices") or profile.get("ProvisionsAllDevices") or entitlements.get("get-task-allow"):
            raise ValueError("An App Store distribution profile is required")
        if profile["ExpirationDate"].replace(tzinfo=timezone.utc) <= datetime.now(timezone.utc):
            raise ValueError("Provisioning profile expired")
        profile_id = profile["UUID"]
        if not re.fullmatch(r"[A-Fa-f0-9-]{36}", profile_id):
            raise ValueError("Invalid profile UUID")
        profiles = PROFILE_DIRECTORY
        profiles.mkdir(parents=True, exist_ok=True)
        installed = profiles / f"{profile_id}.mobileprovision"
        if installed.exists():
            raise ValueError("Will not overwrite an existing provisioning profile")
        state["profile"] = str(installed)
        state_path.write_text(json.dumps(state))
        shutil.copyfile(source_profile, installed); installed.chmod(0o600)
        keychain = folder / "build.keychain-db"
        print("Installing the distribution identity and Apple intermediate certificate.", flush=True)
        password = secrets.token_urlsafe(32)
        state["keychains"] = re.findall(r'"([^"]+)"', execute("security", "list-keychains", "-d", "user", capture=True).stdout.decode())
        state_path.write_text(json.dumps(state))
        execute("security", "create-keychain", "-p", password, str(keychain), capture=True)
        execute("security", "set-keychain-settings", "-lut", "21600", str(keychain), capture=True)
        execute("security", "unlock-keychain", "-p", password, str(keychain), capture=True)
        execute("security", "import", str(cert), "-P", os.environ["APPLE_DISTRIBUTION_P12_PASSWORD"], "-k", str(keychain), "-T", "/usr/bin/codesign", "-T", "/usr/bin/security", capture=True)
        with urlopen(WWDR_G3_URL, timeout=30) as response:
            wwdr = response.read(64 * 1024)
        if hashlib.sha256(wwdr).hexdigest() != WWDR_G3_SHA256:
            raise ValueError("Apple WWDR G3 certificate did not match the reviewed SHA-256 fingerprint")
        wwdr_path = folder / "AppleWWDRCAG3.cer"
        wwdr_path.write_bytes(wwdr)
        execute("security", "import", str(wwdr_path), "-k", str(keychain), capture=True)
        execute("security", "set-key-partition-list", "-S", "apple-tool:,apple:,codesign:", "-s", "-k", password, str(keychain), capture=True)
        execute("security", "list-keychains", "-d", "user", "-s", str(keychain), *state["keychains"], capture=True)
        key_dir = folder / "private_keys"; key_dir.mkdir(mode=0o700)
        material(f"AuthKey_{os.environ['ASC_KEY_ID']}.p8", "ASC_PRIVATE_KEY_BASE64", key_dir)
        archive = folder / "Slangenwissel.xcarchive"
        # Current Info.plist contains a literal build number. Override the archived
        # product only via a temporary Info.plist, leaving tracked sources untouched.
        info = plistlib.loads((ROOT / "Config/Info.plist").read_bytes())
        info["CFBundleVersion"] = os.environ["RELEASE_BUILD_NUMBER"]
        release_info = folder / "Info.plist"; release_info.write_bytes(plistlib.dumps(info))
        print("Archiving the signed iOS application.", flush=True)
        execute("xcodebuild", "-" + project["kind"], project["container"], "-scheme", project["scheme"],
                "-configuration", "Release", "-destination", "generic/platform=iOS", "-archivePath", str(archive),
                "archive", f"DEVELOPMENT_TEAM={team}", f"APP_BUNDLE_IDENTIFIER={bundle}",
                f"INFOPLIST_FILE={release_info}", "CODE_SIGN_STYLE=Manual", "CODE_SIGN_IDENTITY=Apple Distribution",
                f"PROVISIONING_PROFILE_SPECIFIER={profile_id}")
        options = folder / "ExportOptions.plist"
        options.write_bytes(plistlib.dumps({"method": "app-store-connect", "destination": "export", "teamID": team,
                                           "signingStyle": "manual", "signingCertificate": "Apple Distribution",
                                           "provisioningProfiles": {bundle: profile_id}, "manageAppVersionAndBuildNumber": False}))
        export = folder / "export"
        execute("xcodebuild", "-exportArchive", "-archivePath", str(archive), "-exportPath", str(export), "-exportOptionsPlist", str(options))
        ipas = list(export.glob("*.ipa"))
        if len(ipas) != 1:
            raise ValueError("Expected exactly one exported IPA")
        print("Validating and uploading the IPA to App Store Connect.", flush=True)
        upload_environment = {**os.environ, "API_PRIVATE_KEYS_DIR": str(key_dir)}
        execute("xcrun", "altool", "--validate-app", "-f", str(ipas[0]), "-t", "ios", "--apiKey", os.environ["ASC_KEY_ID"], "--apiIssuer", os.environ["ASC_ISSUER_ID"], cwd=folder, env=upload_environment)
        execute("xcrun", "altool", "--upload-app", "-f", str(ipas[0]), "-t", "ios", "--apiKey", os.environ["ASC_KEY_ID"], "--apiIssuer", os.environ["ASC_ISSUER_ID"], cwd=folder, env=upload_environment)
        print("Upload accepted. App Store Connect processing, TestFlight review and tester availability are separate steps.")
    finally:
        cleanup()


if __name__ == "__main__":
    try:
        cleanup() if sys.argv[1:] == ["cleanup"] else release()
    except subprocess.CalledProcessError as error:
        # CalledProcessError's default repr includes arguments (potential passwords).
        print(f"Release command failed with exit code {error.returncode}. Signing arguments are suppressed.", file=sys.stderr)
        raise SystemExit(1)
