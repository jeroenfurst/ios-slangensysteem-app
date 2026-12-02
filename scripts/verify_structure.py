"""Static integrity checks that run on Windows. This does NOT compile Swift or run any test.

Run: python scripts/verify_structure.py
"""
from pathlib import Path
import json
import plistlib
import re
import struct
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
APP = "Slangenwissel"
errors = []


def check(condition, message):
    if not condition:
        errors.append(message)


def swift_files(*folders):
    return [p for folder in folders for p in sorted((ROOT / folder).rglob("*.swift"))]


# Project membership: the generator must have run after adding/removing files.
pbx = (ROOT / f"{APP}.xcodeproj/project.pbxproj").read_text(encoding="utf-8")
for file in swift_files("Sources", "Tests/Integration", "Tests/UI"):
    check(file.relative_to(ROOT).as_posix() in pbx, f"Not in Xcode project (run scripts/generate_project.py): {file.relative_to(ROOT)}")
for line in re.findall(r'"path" = "([^"]+\.swift)"', pbx):
    check((ROOT / line).exists(), f"Project references a missing file: {line}")

# Plists and orientation rule (App Store validation 90474).
for file in [ROOT / "Config/Info.plist", ROOT / "Resources/PrivacyInfo.xcprivacy"]:
    plistlib.loads(file.read_bytes())
info = plistlib.loads((ROOT / "Config/Info.plist").read_bytes())
check(set(info.get("UISupportedInterfaceOrientations~ipad", [])) == {
    "UIInterfaceOrientationPortrait", "UIInterfaceOrientationPortraitUpsideDown",
    "UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight",
}, "iPad multitasking requires all four interface orientations (App Store validation 90474)")
check(info.get("ITSAppUsesNonExemptEncryption") is False, "Declare ITSAppUsesNonExemptEncryption = NO for TestFlight")
check("Local.xcconfig" in (ROOT / "Config/Base.xcconfig").read_text(encoding="utf-8"), "Base.xcconfig must include the untracked Local.xcconfig")

# Shared scheme: both test targets and the local test store flag on the TestAction itself.
scheme = ET.parse(ROOT / f"{APP}.xcodeproj/xcshareddata/xcschemes/{APP}.xcscheme")
check(len(scheme.findall(".//TestableReference")) == 2, "Scheme must run the integration and UI test targets")
test_action = scheme.find("TestAction")
check(test_action is not None and test_action.get("shouldUseLaunchSchemeArgsEnv") == "NO",
      "TestAction must use its own environment (shouldUseLaunchSchemeArgsEnv=NO), otherwise the test flag is ignored")
check(any(v.get("key") == "SLANGENWISSEL_LOCAL_TESTS" for v in scheme.findall(".//TestAction//EnvironmentVariable")),
      "Scheme TestAction must set SLANGENWISSEL_LOCAL_TESTS")

# Localization: parity, format specifiers and every literal key used in code.
translations = {}
for lang in ["nl", "en"]:
    text = (ROOT / f"Resources/{lang}.lproj/Localizable.strings").read_text(encoding="utf-8")
    translations[lang] = {json.loads(f'"{k}"'): json.loads(f'"{v}"') for k, v in re.findall(r'^"((?:[^"\\]|\\.)*)" = "((?:[^"\\]|\\.)*)";$', text, re.M)}
check(translations["nl"].keys() == translations["en"].keys(), "Localization key mismatch between nl and en")
specifiers = lambda s: re.findall(r"%(?:\d+\$)?[@df]", s)
for key, value in translations["nl"].items():
    check(specifiers(value) == specifiers(translations["en"].get(key, "")), f"Format mismatch: {key}")
KEY_CALLS = (r'(?:Text|Button|Label|Section|Toggle|Picker|DatePicker|TextField|LabeledContent|ContentUnavailableView'
             r'|NSLocalizedString|navigationTitle|accessibilityLabel)\("([^"\\]*)"')
used = set()
for file in swift_files("Sources"):
    text = file.read_text(encoding="utf-8")
    keys = re.findall(KEY_CALLS, text) + re.findall(r'(?:return|title:) "([a-z][A-Za-z]*\.[A-Za-z.]+)"', text)
    for key in keys:
        if key:
            used.add(key)
            check(key in translations["nl"], f"Missing localization '{key}' used in {file.name}")
    # A ternary of string literals picks the verbatim String overload and is never translated.
    for match in re.finditer(r'(?:Text|Button|navigationTitle|Label)\([^,()"\n]*\?\s*"[^"]*"\s*:\s*"', text):
        check(False, f"Ternary string literal is not localized in {file.name}: {match.group(0)}")
    for name in re.findall(r'Color\("([^"]+)"\)', text):
        check((ROOT / f"Resources/Assets.xcassets/{name}.colorset/Contents.json").exists(), f"Missing color set {name}")
    for name in re.findall(r'Image\("([^"]+)"\)', text):
        check((ROOT / f"Resources/Assets.xcassets/{name}.imageset/Contents.json").exists(), f"Missing image set {name}")
unused = sorted(set(translations["nl"]) - used)
check(not unused, "Unused localization keys: " + ", ".join(unused))

# App icon: 1024x1024 and opaque (PNG color type 2), required by App Store Connect.
icon = (ROOT / "Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png").read_bytes()
width, height, _, color_type = struct.unpack(">IIBB", icon[16:26])
check((width, height, color_type) == (1024, 1024, 2), "App icon must be an opaque 1024x1024 RGB PNG")
check((ROOT / "Resources/Assets.xcassets/AccentColor.colorset/Contents.json").exists(), "Missing AccentColor")

# Official NBB patterns: SnakePatterns.swift must equal the independently transcribed fixture.
patterns_source = (ROOT / "Sources/Domain/SnakePatterns.swift").read_text(encoding="utf-8")
fixture = json.loads((ROOT / "Tests/Domain/Fixtures/official-patterns.json").read_text(encoding="utf-8"))["periodAssignments"]
for count in range(6, 13):
    block = re.search(rf"{count}: SnakePattern\(playerCount: {count}, periodsByPosition: \[(.*?)\]\)", patterns_source, re.S)
    check(block is not None, f"No pattern for {count} players")
    if not block:
        continue
    rows = [[int(n) for n in row.split(",")] for row in re.findall(r"\[([\d,\s]+)\]", block.group(1))]
    assignments = [[position for position, periods in enumerate(rows) if period in periods] for period in range(1, 9)]
    check(len(rows) == count, f"{count} players: expected {count} rows")
    check(assignments == fixture[str(count)], f"{count} players: SnakePatterns.swift differs from the NBB fixture")
    check(all(len(p) == 5 for p in assignments), f"{count} players: every period needs exactly 5 players")

# SwiftData: fields added after the first release must be Optional for lightweight migration.
SHIPPED = {
    "Team": {"id", "name", "createdAt", "updatedAt"},
    "Player": {"id", "teamID", "name", "jerseyNumber", "defaultOrder", "isActive"},
    "Game": {"id", "teamID", "teamName", "createdAt", "snapshotData", "currentPeriod", "statusRaw"},
}
for model, shipped in SHIPPED.items():
    text = (ROOT / f"Sources/Persistence/{model}.swift").read_text(encoding="utf-8")
    body = text.split("@Model", 1)[1]
    for name, kind in re.findall(r"^    (?:@Attribute\([^)]*\) )?var (\w+): ([^{=\n]+?)(?:\s*=[^\n]*)?$", body, re.M):
        if name not in shipped:
            check(kind.strip().endswith("?"), f"{model}.{name} is new and must be Optional (SwiftData migration)")
    for name in shipped:
        check(re.search(rf"var {name}: ", body) is not None, f"{model}.{name} was removed; installed stores still have it")

tests = sum(len(re.findall(r"^@Test", p.read_text(encoding="utf-8"), re.M)) for p in (ROOT / "Tests/Domain").glob("*.swift"))
if errors:
    print("\n".join(errors))
    raise SystemExit(1)
print(f"PASS: project membership, plists, scheme, localization ({len(translations['nl'])} keys), assets, NBB patterns, SwiftData fields")
print(f"Found {tests} Swift Testing functions. NOT executed: Swift compiler, domain tests, Xcode tests, devices.")
