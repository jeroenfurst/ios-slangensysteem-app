"""Run on a Mac with DEVELOPER_DIR selected. No signing identity is required."""
import json
import os
from pathlib import Path
import re
import subprocess
import sys

from preflight import ROOT, discover

RESULTS = ROOT / "ci-results"
SIGNING = ["CODE_SIGNING_ALLOWED=NO", "CODE_SIGNING_REQUIRED=NO", "CODE_SIGN_IDENTITY=", "DEVELOPMENT_TEAM="]


def run(args, log, check=True):
    RESULTS.mkdir(exist_ok=True)
    print("+ " + " ".join(map(str, args)), flush=True)
    with (RESULTS / log).open("w", encoding="utf-8") as output:
        process = subprocess.Popen(args, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        for line in process.stdout:
            print(line, end="", flush=True)
            output.write(line)
        code = process.wait()
    if code and check:
        raise subprocess.CalledProcessError(code, args)
    return code


def select_simulator(destinations, devices):
    available = {d["udid"] for rows in devices["devices"].values() for d in rows
                 if d.get("isAvailable") and d["name"].startswith("iPhone")}
    candidates = []
    # xcodebuild already filters by the chosen Xcode and deployment target.
    eligible = destinations.split("Ineligible destinations", 1)[0]
    for line in eligible.splitlines():
        if "platform:iOS Simulator" not in line:
            continue
        device_id = re.search(r"\bid:([0-9A-Fa-f-]{36})\b", line)
        version = re.search(r"\bOS:([0-9.]+)", line)
        if device_id and version and device_id[1] in available:
            candidates.append((tuple(map(int, version[1].split("."))), device_id[1]))
    if not candidates:
        raise ValueError("No eligible installed iPhone simulator. Check the pinned Xcode/runner pair; do not download runtimes automatically.")
    return max(candidates)[1]


def simulator():
    project = discover()
    if not project:
        raise ValueError("No Xcode project found")
    common = ["xcodebuild", "-" + project["kind"], project["container"], "-scheme", project["scheme"],
              "-configuration", "Debug"]
    run(common + ["-showdestinations"] + SIGNING, "destinations.log")
    devices = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "--json"]))
    device_id = select_simulator((RESULTS / "destinations.log").read_text(), devices)
    (RESULTS / "simulator-id.txt").write_text(device_id)
    # Start booting now and compile meanwhile: on the Intel runner a never-used simulator spends
    # ~3 minutes on first-boot data migration (seen in CI), which then overlaps the build.
    # No erase: the hosted runner is ephemeral, and erasing only forces that migration again.
    subprocess.run(["xcrun", "simctl", "boot", device_id], capture_output=True)
    destination = ["-destination", f"platform=iOS Simulator,id={device_id}", "-destination-timeout", "60",
                   "-derivedDataPath", "DerivedData/CI"]
    # On a local Mac, remove/rename an earlier ci-results/ios.xcresult before re-running.
    if not project["tests"]:
        run(common + ["build"] + destination + ["-resultBundlePath", str(RESULTS / "ios.xcresult")] + SIGNING, "xcodebuild.log")
        return
    run(common + ["build-for-testing"] + destination + SIGNING, "xcodebuild-build.log")
    subprocess.run(["xcrun", "simctl", "bootstatus", device_id, "-b"], check=True, timeout=600)
    run(common + ["test-without-building"] + destination
        + ["-resultBundlePath", str(RESULTS / "ios.xcresult"),
           "-parallel-testing-enabled", "NO", "-maximum-concurrent-test-simulator-destinations", "1"] + SIGNING,
        "xcodebuild.log")


def package():
    if (ROOT / "Package.swift").exists():
        run(["swift", "test", "--parallel", "--xunit-output", str(RESULTS / "swift-tests.xml")], "swift-test.log")
    else:
        print("No Swift package: Xcode scheme handles application tests")


def collect():
    RESULTS.mkdir(exist_ok=True)
    bundle = RESULTS / "ios.xcresult"
    if bundle.exists():
        run(["xcrun", "xcresulttool", "get", "test-results", "summary", "--path", str(bundle)], "test-summary.json", check=False)
        run(["xcrun", "xcresulttool", "export", "attachments", "--path", str(bundle),
             "--output-path", str(RESULTS / "attachments"), "--only-failures"], "attachment-export.log", check=False)
    if os.environ.get("CI_JOB_STATUS") == "failure" and (RESULTS / "simulator-id.txt").exists():
        device_id = (RESULTS / "simulator-id.txt").read_text().strip()
        run(["xcrun", "simctl", "io", device_id, "screenshot", str(RESULTS / "failure-screen.png")], "screenshot.log", check=False)
    if summary := os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(summary, "a", encoding="utf-8") as file:
            file.write("\n### iOS results\n\nSee `ios-results` artifact for logs, Swift JUnit XML, Xcode result bundle and available failure attachments. Screenshot capture is best-effort; it is not evidence that a failing app launched.\n")


def cleanup():
    path = RESULTS / "simulator-id.txt"
    if path.exists():
        subprocess.run(["xcrun", "simctl", "shutdown", path.read_text().strip()], check=False)


if __name__ == "__main__":
    actions = {"package": package, "simulator": simulator, "collect": collect, "cleanup": cleanup}
    if len(sys.argv) != 2 or sys.argv[1] not in actions:
        raise SystemExit("Usage: python3 scripts/ci/run_ios.py package|simulator|collect|cleanup")
    actions[sys.argv[1]]()
