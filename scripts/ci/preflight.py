"""Cheap Linux gate. No API calls, tokens, third-party packages or macOS required."""
import json
import os
from pathlib import Path, PurePosixPath
import subprocess
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
EXCLUDED = {".git", ".build", "DerivedData", "Pods", "Carthage", "node_modules"}


def documentation_only(paths):
    def documentation(path):
        p = PurePosixPath(path)
        if not p.parts:
            return False
        if p.parts[0] == "docs" or p.suffix.lower() in {".md", ".rst"}:
            return True
        return (p.suffix.lower() == ".txt" or p.name in {"README", "LICENSE", "LICENSE-MIT", "LICENSE-APACHE"}) and not (
                    p.parts[0] in {"Sources", "Tests", "Resources", "Config", "scripts", ".github"}
                    or any(part.endswith((".xcodeproj", ".xcworkspace")) for part in p.parts))
    return bool(paths) and all(documentation(path) for path in paths)


def discover(root=ROOT):
    root = root.resolve()  # Compare like with like; Windows temp paths may use 8.3 short names.
    projects = sorted(p.parent for p in root.rglob("project.pbxproj")
                      if p.parent.suffix == ".xcodeproj" and not EXCLUDED.intersection(p.relative_to(root).parts))
    if not projects:
        return None  # Package.swift alone does not allocate an iOS runner.
    config_path = root / ".github/ios-ci.json"
    config = json.loads(config_path.read_text()) if config_path.exists() else {}
    configured = config.get("workspace") or config.get("project")
    if configured:
        container = (root / configured).resolve()
        if not container.is_relative_to(root.resolve()) or not container.is_dir():
            raise ValueError("Configured project/workspace must exist inside the repository")
    elif len(projects) == 1:
        container = projects[0]
    else:
        raise ValueError("Multiple projects: configure project/workspace and scheme in .github/ios-ci.json")
    if container.suffix not in {".xcodeproj", ".xcworkspace"}:
        raise ValueError("Expected an .xcodeproj or .xcworkspace container")
    marker = "project.pbxproj" if container.suffix == ".xcodeproj" else "contents.xcworkspacedata"
    if not (container / marker).is_file():
        raise ValueError("Configured container is missing " + marker)
    candidates = sorted(p for p in root.rglob("xcshareddata/xcschemes/*.xcscheme")
                        if not EXCLUDED.intersection(p.relative_to(root).parts)
                        and (container.suffix == ".xcworkspace" or container in p.parents))
    scheme_name = config.get("scheme")
    if scheme_name:
        candidates = [p for p in candidates if p.stem == scheme_name]
    if len(candidates) != 1:
        raise ValueError("Commit one shared scheme, or select an unambiguous scheme in .github/ios-ci.json")
    scheme = candidates[0]
    tree = ET.parse(scheme)
    tests = any(item.get("skipped") != "YES" for item in tree.findall(".//TestableReference"))
    tests = tests or bool(tree.findall(".//TestPlanReference"))
    return {"container": container.relative_to(root).as_posix(),
            "kind": "workspace" if container.suffix == ".xcworkspace" else "project",
            "scheme": scheme.stem, "tests": tests}


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)


def changed_files(event_name, event):
    if event_name == "workflow_dispatch":
        return None
    if event_name == "pull_request":
        base = event["pull_request"]["base"]["sha"]
        head = event["pull_request"]["head"]["sha"]
        # All PR changes, including renames/deletions, not only its last commit.
        try:
            base = git("merge-base", base, head).decode().strip()
        except subprocess.CalledProcessError:
            return None
    elif event_name == "push":
        base, head = event.get("before", ""), event["after"]
        if not base or set(base) == {"0"}:
            return None  # Initial push: inspect/build the checked-out project.
    else:
        return None
    try:
        return [path for path in git("diff", "--name-only", "--no-renames", "-z", base, head).decode().split("\0") if path]
    except subprocess.CalledProcessError:
        # Force-push/expired base: never mistake an unknown diff for docs-only.
        return None


def decide(root, paths, draft=False, manual=False):
    if draft and not manual:
        return False, "Draft PR: macOS waits until ready for review"
    if paths == [] and not manual:
        return False, "No changed files: no macOS runner"
    if paths is not None and documentation_only(paths) and not manual:
        return False, "Documentation-only change: no macOS runner"
    project = discover(root)
    return (True, f"Build/test {project['container']} / {project['scheme']}") if project else (False, "No Xcode project yet: no macOS runner")


def main():
    event_name = os.environ.get("GITHUB_EVENT_NAME", "workflow_dispatch")
    event_file = os.environ.get("GITHUB_EVENT_PATH")
    event = json.loads(Path(event_file).read_text()) if event_file else {}
    run, reason = decide(ROOT, changed_files(event_name, event),
                         event.get("pull_request", {}).get("draft", False), event_name == "workflow_dispatch")
    print(reason)
    if output := os.environ.get("GITHUB_OUTPUT"):
        with open(output, "a", encoding="utf-8") as file:
            file.write(f"run_macos={str(run).lower()}\n")
    if summary := os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(summary, "a", encoding="utf-8") as file:
            file.write(f"### CI preflight\n\n{reason}\n")


if __name__ == "__main__":
    main()
