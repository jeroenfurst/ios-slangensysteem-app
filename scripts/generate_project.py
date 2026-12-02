"""Generate the committed, dependency-free Xcode project, shared scheme, Info.plist and PrivacyInfo.

Run with Python 3 after adding or removing Swift files: python scripts/generate_project.py
Do not hand-edit project.pbxproj, the scheme, Config/Info.plist or Resources/PrivacyInfo.xcprivacy.
IDs are hashes of stable keys, so regenerating gives a minimal diff.
"""
from pathlib import Path
import hashlib
import json
import plistlib
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
APP = "Slangenwissel"
DEPLOYMENT_TARGET = "17.0"
LOCAL_TEST_FLAG = "SLANGENWISSEL_LOCAL_TESTS"


def write(path, value):
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(value, encoding="utf-8", newline="\n")


def plist(path, data):
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(plistlib.dumps(data))


plist("Config/Info.plist", {
    "CFBundleDevelopmentRegion": "nl", "CFBundleDisplayName": "$(APP_DISPLAY_NAME)",
    "CFBundleExecutable": "$(EXECUTABLE_NAME)", "CFBundleIdentifier": "$(PRODUCT_BUNDLE_IDENTIFIER)",
    "CFBundleInfoDictionaryVersion": "6.0", "CFBundleName": "$(PRODUCT_NAME)", "CFBundlePackageType": "APPL",
    "CFBundleShortVersionString": "0.2.0", "CFBundleVersion": "1", "LSRequiresIPhoneOS": True,
    "LSApplicationCategoryType": "public.app-category.sports",
    "ITSAppUsesNonExemptEncryption": False,
    "UILaunchScreen": {"UIColorName": "BrandBackground", "UIImageName": "BrandMark"},
    "UIApplicationSceneManifest": {"UIApplicationSupportsMultipleScenes": False, "UISceneConfigurations": {}},
    "UISupportedInterfaceOrientations": ["UIInterfaceOrientationPortrait", "UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"],
    # App Store validation 90474: iPad multitasking needs all four orientations.
    "UISupportedInterfaceOrientations~ipad": [
        "UIInterfaceOrientationPortrait", "UIInterfaceOrientationPortraitUpsideDown",
        "UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight",
    ],
})
# Fully offline: no tracking, no collected data, no required-reason APIs used by app code.
plist("Resources/PrivacyInfo.xcprivacy", {
    "NSPrivacyTracking": False, "NSPrivacyTrackingDomains": [], "NSPrivacyCollectedDataTypes": [],
    "NSPrivacyAccessedAPITypes": [],
})

objects = {}


def ident(key):
    return hashlib.sha256(key.encode()).hexdigest()[:24].upper()


def add(key, isa, **properties):
    uid = ident(key)
    objects[uid] = dict(isa=isa, **properties)
    return uid


def ref(path, kind):
    return add("file:" + path, "PBXFileReference", lastKnownFileType=kind, path=path, sourceTree="<group>")


def build(key, uid):
    return add("build:" + key, "PBXBuildFile", fileRef=uid)


source_refs, source_builds = [], []
for path in sorted((ROOT / "Sources").rglob("*.swift")):
    name = path.relative_to(ROOT).as_posix()
    uid = ref(name, "sourcecode.swift")
    source_refs.append(uid)
    source_builds.append(build(name, uid))
resource_refs, resource_builds = [], []
for name, kind in [("Resources/PrivacyInfo.xcprivacy", "text.xml"), ("Resources/Assets.xcassets", "folder.assetcatalog")]:
    uid = ref(name, kind)
    resource_refs.append(uid)
    resource_builds.append(build(name, uid))
locales = [add("locale:" + lang, "PBXFileReference", lastKnownFileType="text.plist.strings", name=lang,
               path=f"Resources/{lang}.lproj/Localizable.strings", sourceTree="<group>") for lang in ["nl", "en"]]
localized = add("localizations", "PBXVariantGroup", children=locales, name="Localizable.strings", sourceTree="<group>")
resource_refs.append(localized)
resource_builds.append(build("localizations", localized))
config = ref("Config/Base.xcconfig", "text.xcconfig")
products, targets = [], []
TARGETS = [(APP, None, "application"),
           (APP + "IntegrationTests", "Tests/Integration", "bundle.unit-test"),
           (APP + "UITests", "Tests/UI", "bundle.ui-testing")]
target_ids = {name: ident("target:" + name) for name, _, _ in TARGETS}

for name, testdir, product_type in TARGETS:
    is_app = testdir is None
    product = add("product:" + name, "PBXFileReference", explicitFileType="wrapper.application" if is_app else "wrapper.cfbundle",
                  includeInIndex="0", path=name + (".app" if is_app else ".xctest"), sourceTree="BUILT_PRODUCTS_DIR")
    products.append(product)
    files = source_builds if is_app else []
    if testdir:
        for path in sorted((ROOT / testdir).glob("*.swift")):
            rel = path.relative_to(ROOT).as_posix()
            uid = ref(rel, "sourcecode.swift")
            source_refs.append(uid)
            files.append(build(rel, uid))
    phases = [
        add("sources:" + name, "PBXSourcesBuildPhase", buildActionMask="2147483647", files=files, runOnlyForDeploymentPostprocessing="0"),
        add("frameworks:" + name, "PBXFrameworksBuildPhase", buildActionMask="2147483647", files=[], runOnlyForDeploymentPostprocessing="0"),
        add("resources:" + name, "PBXResourcesBuildPhase", buildActionMask="2147483647", files=resource_builds if is_app else [], runOnlyForDeploymentPostprocessing="0"),
    ]
    configurations = []
    for mode in ["Debug", "Release"]:
        settings = {
            "PRODUCT_NAME": "$(TARGET_NAME)", "SWIFT_VERSION": "6.0", "IPHONEOS_DEPLOYMENT_TARGET": DEPLOYMENT_TARGET,
            "SDKROOT": "iphoneos", "TARGETED_DEVICE_FAMILY": "1,2", "CODE_SIGN_STYLE": "Automatic",
            "SWIFT_STRICT_CONCURRENCY": "complete", "SWIFT_OPTIMIZATION_LEVEL": "-Onone" if mode == "Debug" else "-O",
            "ENABLE_TESTABILITY": "YES" if mode == "Debug" else "NO",
            "DEBUG_INFORMATION_FORMAT": "dwarf" if mode == "Debug" else "dwarf-with-dsym",
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG" if mode == "Debug" else "",
        }
        if is_app:
            settings.update({
                "PRODUCT_BUNDLE_IDENTIFIER": "$(APP_BUNDLE_IDENTIFIER)", "INFOPLIST_FILE": "Config/Info.plist",
                "GENERATE_INFOPLIST_FILE": "NO", "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
                "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
                # Theme.swift declares the color accessors; generated symbols would clash.
                "ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS": "NO",
                "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks"],
            })
        else:
            settings.update({"PRODUCT_BUNDLE_IDENTIFIER": "$(APP_BUNDLE_IDENTIFIER)." + name, "GENERATE_INFOPLIST_FILE": "YES"})
            if product_type == "bundle.unit-test":
                settings.update({"TEST_HOST": f"$(BUILT_PRODUCTS_DIR)/{APP}.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/{APP}", "BUNDLE_LOADER": "$(TEST_HOST)"})
            else:
                settings["TEST_TARGET_NAME"] = APP
        configurations.append(add("config:" + name + mode, "XCBuildConfiguration", baseConfigurationReference=config, buildSettings=settings, name=mode))
    configlist = add("configs:" + name, "XCConfigurationList", buildConfigurations=configurations, defaultConfigurationIsVisible="0", defaultConfigurationName="Release")
    dependencies = []
    if not is_app:
        proxy = add("proxy:" + name, "PBXContainerItemProxy", containerPortal=ident("project"), proxyType="1", remoteGlobalIDString=target_ids[APP], remoteInfo=APP)
        dependencies.append(add("dependency:" + name, "PBXTargetDependency", target=target_ids[APP], targetProxy=proxy))
    targets.append(add("target:" + name, "PBXNativeTarget", buildConfigurationList=configlist, buildPhases=phases, buildRules=[],
                       dependencies=dependencies, name=name, productName=name, productReference=product,
                       productType="com.apple.product-type." + product_type))

productgroup = add("products", "PBXGroup", children=products, name="Products", sourceTree="<group>")
main = add("main", "PBXGroup", children=source_refs + resource_refs + [config, productgroup], sourceTree="<group>")
projectconfigs = [add("projectconfig:" + mode, "XCBuildConfiguration", buildSettings={"CLANG_ENABLE_MODULES": "YES", "CLANG_ENABLE_OBJC_ARC": "YES"}, name=mode) for mode in ["Debug", "Release"]]
projectlist = add("projectconfigs", "XCConfigurationList", buildConfigurations=projectconfigs, defaultConfigurationIsVisible="0", defaultConfigurationName="Release")
project = add("project", "PBXProject", attributes={"LastUpgradeCheck": "1600", "BuildIndependentTargetsInParallel": "YES"},
              buildConfigurationList=projectlist, compatibilityVersion="Xcode 14.0", developmentRegion="nl", hasScannedForEncodings="0",
              knownRegions=["nl", "en", "Base"], mainGroup=main, productRefGroup=productgroup, projectDirPath="", projectRoot="", targets=targets)


def encode(value, level=0):
    if isinstance(value, dict):
        return "{\n" + "\n".join("\t" * (level + 1) + json.dumps(k) + " = " + encode(v, level + 1) + ";" for k, v in value.items()) + "\n" + "\t" * level + "}"
    if isinstance(value, list):
        return "(" + ", ".join(encode(v, level) for v in value) + ")"
    return json.dumps(str(value))


write(f"{APP}.xcodeproj/project.pbxproj", "// !$*UTF8*$!\n" + encode({"archiveVersion": "1", "classes": {}, "objectVersion": "56", "objects": objects, "rootObject": project}) + "\n")

scheme = ET.Element("Scheme", LastUpgradeVersion="1600", version="1.3")
action = ET.SubElement(scheme, "BuildAction", parallelizeBuildables="YES", buildImplicitDependencies="YES")
entries = ET.SubElement(action, "BuildActionEntries")


def buildable(parent, name):
    ET.SubElement(parent, "BuildableReference", BuildableIdentifier="primary", BlueprintIdentifier=target_ids[name],
                  BuildableName=name + (".app" if name == APP else ".xctest"), BlueprintName=name, ReferencedContainer=f"container:{APP}.xcodeproj")


for name in target_ids:
    is_app = name == APP
    entry = ET.SubElement(entries, "BuildActionEntry", buildForTesting="YES", buildForRunning="YES" if is_app else "NO",
                          buildForProfiling="YES" if is_app else "NO", buildForArchiving="YES" if is_app else "NO", buildForAnalyzing="YES")
    buildable(entry, name)
test = ET.SubElement(scheme, "TestAction", buildConfiguration="Debug", selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB",
                     selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB", shouldUseLaunchSchemeArgsEnv="NO")
testables = ET.SubElement(test, "Testables")
for name in list(target_ids)[1:]:
    buildable(ET.SubElement(testables, "TestableReference", skipped="NO"), name)
test_environment = ET.SubElement(test, "EnvironmentVariables")
ET.SubElement(test_environment, "EnvironmentVariable", key=LOCAL_TEST_FLAG, value="1", isEnabled="YES")
launch = ET.SubElement(scheme, "LaunchAction", buildConfiguration="Debug", selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB",
                       selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB", launchStyle="0", useCustomWorkingDirectory="NO",
                       ignoresPersistentStateOnLaunch="NO", debugDocumentVersioning="YES", allowLocationSimulation="NO")
buildable(ET.SubElement(launch, "BuildableProductRunnable", runnableDebuggingMode="0"), APP)
profile = ET.SubElement(scheme, "ProfileAction", buildConfiguration="Release", shouldUseLaunchSchemeArgsEnv="YES", savedToolIdentifier="",
                        useCustomWorkingDirectory="NO", debugDocumentVersioning="YES")
buildable(ET.SubElement(profile, "BuildableProductRunnable", runnableDebuggingMode="0"), APP)
ET.SubElement(scheme, "AnalyzeAction", buildConfiguration="Debug")
ET.SubElement(scheme, "ArchiveAction", buildConfiguration="Release", revealArchiveInOrganizer="YES")
ET.indent(scheme)
write(f"{APP}.xcodeproj/xcshareddata/xcschemes/{APP}.xcscheme", '<?xml version="1.0" encoding="UTF-8"?>\n' + ET.tostring(scheme, encoding="unicode") + "\n")
print(f"Generated Xcode project: {len(source_refs)} sources, {len(TARGETS)} targets")
