"""Regenerate the dependency-free Xcode project from the repository files."""
from pathlib import Path
import hashlib

root = Path(__file__).resolve().parent.parent
sources = sorted((root / "SnakeCoach").rglob("*.swift"))
tests = sorted((root / "SnakeCoachTests").glob("*.swift"))
fixture = root / "SnakeCoachTests/Fixtures/official-patterns.json"
assets = root / "SnakeCoach/Resources/Assets.xcassets"


def uid(value):
    return hashlib.sha1(value.encode()).hexdigest()[:24].upper()


def obj(identifier, content):
    return f"\t\t{identifier} = {content};\n"


project = uid("project")
main_group = uid("main")
app_group = uid("app-group")
test_group = uid("test-group")
products = uid("products")
app_target = uid("app-target")
test_target = uid("test-target")
app_product = uid("app-product")
test_product = uid("test-product")
app_sources = uid("app-sources")
test_sources = uid("test-sources")
app_resources = uid("app-resources")
test_resources = uid("test-resources")
app_frameworks = uid("app-frameworks")
test_frameworks = uid("test-frameworks")
target_dependency = uid("test-dependency")
container_proxy = uid("container-proxy")
project_configs = uid("project-configs")
app_configs = uid("app-configs")
test_configs = uid("test-configs")
objects = []

app_refs = []
test_refs = []
for path, group, phase in [(p, app_refs, app_sources) for p in sources] + [(p, test_refs, test_sources) for p in tests]:
    relative = path.relative_to(root).as_posix()
    ref = uid("ref:" + relative)
    build = uid("build:" + relative)
    group.append(ref)
    objects.append(obj(ref, f'{{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = "{relative}"; sourceTree = "<group>"; }}'))
    objects.append(obj(build, f'{{isa = PBXBuildFile; fileRef = {ref}; }}'))

for path, phase in [(fixture, test_resources), (assets, app_resources)]:
    relative = path.relative_to(root).as_posix()
    ref = uid("ref:" + relative)
    build = uid("build:" + relative)
    (test_refs if phase == test_resources else app_refs).append(ref)
    file_type = "folder.assetcatalog" if path == assets else "text.json"
    objects.append(obj(ref, f'{{isa = PBXFileReference; lastKnownFileType = {file_type}; path = "{relative}"; sourceTree = "<group>"; }}'))
    objects.append(obj(build, f'{{isa = PBXBuildFile; fileRef = {ref}; }}'))

objects.extend([
    obj(app_product, '{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = SnakeCoach.app; sourceTree = BUILT_PRODUCTS_DIR; }'),
    obj(test_product, '{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = SnakeCoachTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }'),
    obj(main_group, f'{{isa = PBXGroup; children = ({app_group}, {test_group}, {products}); sourceTree = "<group>"; }}'),
    obj(app_group, f'{{isa = PBXGroup; children = ({", ".join(app_refs)}); name = SnakeCoach; sourceTree = "<group>"; }}'),
    obj(test_group, f'{{isa = PBXGroup; children = ({", ".join(test_refs)}); name = SnakeCoachTests; sourceTree = "<group>"; }}'),
    obj(products, f'{{isa = PBXGroup; children = ({app_product}, {test_product}); name = Products; sourceTree = "<group>"; }}'),
])

for phase, files, kind in [
    (app_sources, sources, "PBXSourcesBuildPhase"),
    (test_sources, tests, "PBXSourcesBuildPhase"),
    (app_resources, [assets], "PBXResourcesBuildPhase"),
    (test_resources, [fixture], "PBXResourcesBuildPhase"),
    (app_frameworks, [], "PBXFrameworksBuildPhase"),
    (test_frameworks, [], "PBXFrameworksBuildPhase"),
]:
    builds = [uid("build:" + p.relative_to(root).as_posix()) for p in files]
    objects.append(obj(phase, f'{{isa = {kind}; buildActionMask = 2147483647; files = ({", ".join(builds)}); runOnlyForDeploymentPostprocessing = 0; }}'))

objects.extend([
    obj(container_proxy, f'{{isa = PBXContainerItemProxy; containerPortal = {project}; proxyType = 1; remoteGlobalIDString = {app_target}; remoteInfo = SnakeCoach; }}'),
    obj(target_dependency, f'{{isa = PBXTargetDependency; target = {app_target}; targetProxy = {container_proxy}; }}'),
    obj(app_target, f'{{isa = PBXNativeTarget; buildConfigurationList = {app_configs}; buildPhases = ({app_sources}, {app_frameworks}, {app_resources}); buildRules = (); dependencies = (); name = SnakeCoach; productName = SnakeCoach; productReference = {app_product}; productType = "com.apple.product-type.application"; }}'),
    obj(test_target, f'{{isa = PBXNativeTarget; buildConfigurationList = {test_configs}; buildPhases = ({test_sources}, {test_frameworks}, {test_resources}); buildRules = (); dependencies = ({target_dependency}); name = SnakeCoachTests; productName = SnakeCoachTests; productReference = {test_product}; productType = "com.apple.product-type.bundle.unit-test"; }}'),
    obj(project, f'{{isa = PBXProject; attributes = {{BuildIndependentTargetsInParallel = YES; LastUpgradeCheck = 2700; TargetAttributes = {{{app_target} = {{CreatedOnToolsVersion = 27.0; }}; {test_target} = {{CreatedOnToolsVersion = 27.0; TestTargetID = {app_target}; }}; }}; }}; buildConfigurationList = {project_configs}; compatibilityVersion = "Xcode 14.0"; developmentRegion = nl; hasScannedForEncodings = 0; knownRegions = (nl, Base); mainGroup = {main_group}; productRefGroup = {products}; projectDirPath = ""; projectRoot = ""; targets = ({app_target}, {test_target}); }}'),
])


def configuration(name, owner, settings):
    identifier = uid(f"config:{owner}:{name}")
    entries = " ".join(f'{key} = {value};' for key, value in settings.items())
    objects.append(obj(identifier, f'{{isa = XCBuildConfiguration; buildSettings = {{{entries}}}; name = {name}; }}'))
    return identifier


for name in ("Debug", "Release"):
    configuration(name, "project", {
        "CLANG_ENABLE_MODULES": "YES", "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
        "SWIFT_VERSION": "5.0", "SDKROOT": "iphoneos",
        "ENABLE_TESTABILITY": "YES" if name == "Debug" else "NO",
    })
    configuration(name, "app", {
        "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
        "CODE_SIGN_STYLE": "Automatic", "CURRENT_PROJECT_VERSION": "1",
        "GENERATE_INFOPLIST_FILE": "YES", "INFOPLIST_KEY_CFBundleDisplayName": '"Slangenwissel"',
        "INFOPLIST_KEY_LSApplicationCategoryType": '"public.app-category.sports"',
        "IPHONEOS_DEPLOYMENT_TARGET": "17.0", "MARKETING_VERSION": "0.1.0",
        "PRODUCT_BUNDLE_IDENTIFIER": "nl.snakecoach.app",
        "PRODUCT_NAME": '"$(TARGET_NAME)"', "SUPPORTED_PLATFORMS": '"iphoneos iphonesimulator"',
        "SWIFT_VERSION": "5.0", "TARGETED_DEVICE_FAMILY": '"1,2"',
        "SWIFT_EMIT_LOC_STRINGS": "YES",
    })
    configuration(name, "tests", {
        "BUNDLE_LOADER": '"$(TEST_HOST)"', "CODE_SIGN_STYLE": "Automatic",
        "GENERATE_INFOPLIST_FILE": "YES", "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
        "PRODUCT_BUNDLE_IDENTIFIER": "nl.snakecoach.app.tests",
        "PRODUCT_NAME": '"$(TARGET_NAME)"', "SWIFT_VERSION": "5.0",
        "TARGETED_DEVICE_FAMILY": '"1,2"',
        "TEST_HOST": '"$(BUILT_PRODUCTS_DIR)/SnakeCoach.app/SnakeCoach"',
    })

for owner, list_id in [("project", project_configs), ("app", app_configs), ("tests", test_configs)]:
    debug = uid(f"config:{owner}:Debug")
    release = uid(f"config:{owner}:Release")
    objects.append(obj(list_id, f'{{isa = XCConfigurationList; buildConfigurations = ({debug}, {release}); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; }}'))

output = root / "SnakeCoach.xcodeproj/project.pbxproj"
output.parent.mkdir(parents=True, exist_ok=True)
output.write_text("// !$*UTF8*$!\n{\n archiveVersion = 1;\n classes = {};\n objectVersion = 56;\n objects = {\n" + "".join(objects) + f" }};\n rootObject = {project};\n}}\n", encoding="utf-8")
print(output)
