import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
import os
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import preflight
from run_ios import select_simulator
import release


class PreflightTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

    def project(self, name="Example", tests=True):
        path = self.root / f"{name}.xcodeproj"
        path.mkdir()
        (path / "project.pbxproj").write_text("{}")
        schemes = path / "xcshareddata/xcschemes"
        schemes.mkdir(parents=True)
        content = '<TestableReference skipped="NO"/>' if tests else ""
        (schemes / f"{name}.xcscheme").write_text(f"<Scheme><TestAction><Testables>{content}</Testables></TestAction></Scheme>")
        return path

    def test_empty_repository_allocates_no_macos_even_manually(self):
        self.assertFalse(preflight.decide(self.root, None, manual=True)[0])

    def test_package_without_ios_project_allocates_no_macos(self):
        (self.root / "Package.swift").write_text("// swift-tools-version: 6.0")
        self.assertFalse(preflight.decide(self.root, ["Package.swift"])[0])

    def test_documentation_only_skips_macos(self):
        self.project()
        self.assertFalse(preflight.decide(self.root, ["README.md", "AGENTS.md", "docs/screen.png", ".github/README.md", "scripts/ci/README.md"])[0])

    def test_mixed_change_builds(self):
        self.project()
        self.assertTrue(preflight.decide(self.root, ["README.md", "Sources/App.swift"])[0])

    def test_resource_text_and_pipeline_changes_build(self):
        for path in ["Resources/template.txt", ".github/workflows/ios-ci.yml", "Config/Base.xcconfig", "scripts/ci/run_ios.py", "App.xcodeproj/notes.txt"]:
            with self.subTest(path=path):
                self.assertFalse(preflight.documentation_only([path]))

    def test_draft_skips_manual_overrides(self):
        self.project()
        self.assertFalse(preflight.decide(self.root, ["Sources/App.swift"], draft=True)[0])
        self.assertTrue(preflight.decide(self.root, ["README.md"], draft=True, manual=True)[0])

    def test_no_changes_skips(self):
        self.project()
        self.assertFalse(preflight.decide(self.root, [])[0])

    def test_project_with_and_without_tests(self):
        path = self.project(tests=False)
        self.assertFalse(preflight.discover(self.root)["tests"])
        scheme = path / "xcshareddata/xcschemes/Example.xcscheme"
        scheme.write_text('<Scheme><TestAction><TestPlans><TestPlanReference reference="container:Tests.xctestplan"/></TestPlans></TestAction></Scheme>')
        self.assertTrue(preflight.discover(self.root)["tests"])

    def test_missing_shared_scheme_fails_before_macos(self):
        path = self.project()
        (path / "xcshareddata/xcschemes/Example.xcscheme").unlink()
        with self.assertRaises(ValueError):
            preflight.discover(self.root)

    def test_ambiguous_projects_require_configuration(self):
        self.project("One"); self.project("Two")
        with self.assertRaises(ValueError):
            preflight.discover(self.root)
        (self.root / ".github").mkdir()
        (self.root / ".github/ios-ci.json").write_text(json.dumps({"project": "Two.xcodeproj", "scheme": "Two"}))
        self.assertEqual(preflight.discover(self.root)["scheme"], "Two")

    def test_path_escape_rejected(self):
        self.project()
        (self.root / ".github").mkdir()
        (self.root / ".github/ios-ci.json").write_text(json.dumps({"project": ".."}))
        with self.assertRaises(ValueError):
            preflight.discover(self.root)

    def test_initial_push_does_not_compare_zero_sha(self):
        self.assertIsNone(preflight.changed_files("push", {"before": "0" * 40, "after": "1" * 40}))

    def test_force_push_missing_base_is_conservative(self):
        with patch.object(preflight, "git", side_effect=subprocess.CalledProcessError(1, "git")):
            self.assertIsNone(preflight.changed_files("push", {"before": "2" * 40, "after": "1" * 40}))

    def test_rename_checks_both_old_and_new_paths(self):
        with patch.object(preflight, "git", return_value=b"Sources/App.swift\0docs/App.swift\0") as mocked:
            paths = preflight.changed_files("push", {"before": "2" * 40, "after": "1" * 40})
            self.assertIn("--no-renames", mocked.call_args.args)
            self.assertFalse(preflight.documentation_only(paths))


class SimulatorTests(unittest.TestCase):
    def test_uses_latest_eligible_available_iphone_not_ipad(self):
        older, newer, ipad, missing = (f"00000000-0000-0000-0000-{i:012d}" for i in range(4))
        devices = {"devices": {"iOS": [{"name": "iPhone 17", "udid": older, "isAvailable": True},
                                          {"name": "iPhone Air", "udid": newer, "isAvailable": True},
                                          {"name": "iPad", "udid": ipad, "isAvailable": True},
                                          {"name": "iPhone 17", "udid": missing, "isAvailable": False}]}}
        destinations = f"{{ platform:iOS Simulator, arch:arm64, id:{older}, OS:26.4, name:iPhone 17 }}\n{{ platform:iOS Simulator, id:{newer}, OS:26.5, name:iPhone Air }}\n{{ platform:iOS Simulator, id:{ipad}, OS:26.6, name:iPad }}\nIneligible destinations:\n{{ platform:iOS Simulator, id:{missing}, OS:27.0, name:iPhone 17 }}"
        self.assertEqual(select_simulator(destinations, devices), newer)

    def test_no_runtime_is_an_error_not_an_auto_download(self):
        with self.assertRaises(ValueError):
            select_simulator("Any iOS Simulator Device", {"devices": {}})


class WorkflowPolicyTests(unittest.TestCase):
    def test_only_personal_standard_hosted_runners(self):
        root = Path(__file__).resolve().parents[3]
        workflows = list((root / ".github/workflows").glob("*.yml"))
        self.assertEqual({p.name for p in workflows}, {"ios-ci.yml", "ios-release.yml"})
        for path in workflows:
            text = path.read_text()
            self.assertIn("jeroenfurst/ios-slangensysteem-app", text)
            self.assertNotIn("pull_request_target:", text)
            self.assertNotIn("self-hosted", text)
            self.assertNotIn("copilot", text.lower())
            for line in text.splitlines():
                if "runs-on:" in line:
                    if path.name == "ios-release.yml":
                        self.assertEqual(line.strip(), "runs-on: macos-26-intel")
                    else:
                        self.assertIn(line.strip(), ["runs-on: ubuntu-24.04", "runs-on: macos-26-intel"])
                if "uses:" in line:
                    self.assertRegex(line, r"actions/(checkout|upload-artifact)@[a-f0-9]{40}")

    def test_release_requires_explicit_dispatch_from_main(self):
        text = (Path(__file__).resolve().parents[3] / ".github/workflows/ios-release.yml").read_text()
        self.assertIn("vars.IOS_RELEASE_ENABLED == 'true'", text)
        self.assertIn("github.ref == 'refs/heads/main'", text)
        self.assertIn("inputs.confirmation == 'UPLOAD_TO_TESTFLIGHT'", text)
        self.assertIn("workflow_dispatch:", text)
        self.assertNotIn("  push:", text)
        self.assertNotIn("  pull_request:", text)


class ReleaseBoundaryTests(unittest.TestCase):
    def test_release_refuses_another_repository_before_reading_secrets(self):
        with patch.dict(os.environ, {"GITHUB_REPOSITORY": "someone/other", "GITHUB_REF": "refs/heads/main"}, clear=True):
            with self.assertRaisesRegex(ValueError, "Only the personal repository"):
                release.release()

    def test_release_refuses_missing_configuration_without_creating_material(self):
        with patch.dict(os.environ, {"GITHUB_REPOSITORY": "jeroenfurst/ios-slangensysteem-app", "GITHUB_REF": "refs/heads/main"}, clear=True):
            with self.assertRaisesRegex(ValueError, "Missing release settings"):
                release.release()


if __name__ == "__main__":
    unittest.main()
