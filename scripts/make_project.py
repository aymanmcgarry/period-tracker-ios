#!/usr/bin/env python3
"""Writes Cyclamen.xcodeproj from the description below.

Xcode follows the folders by itself, so run this only after changing a target or a build setting.
"""
import hashlib
from pathlib import Path

PROJECT = Path(__file__).resolve().parent.parent / "Cyclamen.xcodeproj"
APP_ID = "app.cyclamen.ios"

# target: (product file, product kind, file type, folders, targets it needs, build settings)
TARGETS = {
    "Cyclamen": ("Cyclamen.app", "application", "wrapper.application", ["App", "Shared"], ["CyclamenWidgets"], {
        "PRODUCT_BUNDLE_IDENTIFIER": APP_ID,
        "INFOPLIST_FILE": "Config/App-Info.plist",
        "CODE_SIGN_ENTITLEMENTS": "Config/Cyclamen.entitlements",
        "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
        "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks",
        "INFOPLIST_KEY_CFBundleDisplayName": "Cyclamen",
        "INFOPLIST_KEY_ITSAppUsesNonExemptEncryption": "NO",
        "INFOPLIST_KEY_UISupportedInterfaceOrientations": "UIInterfaceOrientationPortrait",
        "INFOPLIST_KEY_NSFaceIDUsageDescription": "Opens your dates when you turn on the lock. For example, Face ID checks it’s you before the calendar shows.",
        "INFOPLIST_KEY_NSHealthShareUsageDescription": "Reads the period days you already keep in Health. For example, if you logged March 3 to 7 there, Cyclamen adds it so your estimates use your own cycles.",
        "INFOPLIST_KEY_NSHealthUpdateUsageDescription": "Saves the period days you log. For example, when you log March 3 to 7 in Cyclamen, those five days also show in Health. Estimates are never saved.",
    }),
    "CyclamenWidgets": ("CyclamenWidgets.appex", "app-extension", "wrapper.app-extension", ["Shared", "Widgets"], [], {
        "PRODUCT_BUNDLE_IDENTIFIER": f"{APP_ID}.widgets",
        "INFOPLIST_FILE": "Config/Widgets-Info.plist",
        "CODE_SIGN_ENTITLEMENTS": "Config/Widgets.entitlements",
        "INFOPLIST_KEY_CFBundleDisplayName": "Cyclamen",
        "APPLICATION_EXTENSION_API_ONLY": "YES",
        "SKIP_INSTALL": "YES",
        "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks",
    }),
    "CyclamenTests": ("CyclamenTests.xctest", "bundle.unit-test", "wrapper.cfbundle", ["Tests", "TestStore"], ["Cyclamen"], {
        "PRODUCT_BUNDLE_IDENTIFIER": f"{APP_ID}.tests",
        "TEST_HOST": "$(BUILT_PRODUCTS_DIR)/Cyclamen.app/Cyclamen",
        "BUNDLE_LOADER": "$(TEST_HOST)",
    }),
    "CyclamenUITests": ("CyclamenUITests.xctest", "bundle.ui-testing", "wrapper.cfbundle", ["UITests", "TestStore", "translations"], ["Cyclamen"], {
        "PRODUCT_BUNDLE_IDENTIFIER": f"{APP_ID}.uitests",
        "TEST_TARGET_NAME": "Cyclamen",
    }),
}
EVERY_TARGET = {"PRODUCT_NAME": "$(TARGET_NAME)"}
WHOLE_PROJECT = {
    "SDKROOT": "iphoneos", "IPHONEOS_DEPLOYMENT_TARGET": "18.0", "TARGETED_DEVICE_FAMILY": "1", "SWIFT_VERSION": "5.0",
    "MARKETING_VERSION": "1.0", "CURRENT_PROJECT_VERSION": "1", "GENERATE_INFOPLIST_FILE": "YES", "CODE_SIGN_STYLE": "Automatic",
    "CLANG_ENABLE_MODULES": "YES", "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
}
FLAVORS = {
    "Debug": {"SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG", "SWIFT_OPTIMIZATION_LEVEL": "-Onone", "ENABLE_TESTABILITY": "YES",
              "ONLY_ACTIVE_ARCH": "YES", "DEBUG_INFORMATION_FORMAT": "dwarf"},
    "Release": {"SWIFT_COMPILATION_MODE": "wholemodule", "VALIDATE_PRODUCT": "YES", "DEBUG_INFORMATION_FORMAT": "dwarf-with-dsym"},
}
ALL_FILES = "2147483647"


def key(name):
    """The same name always gives the same 24-digit id, so the file only changes when something real does."""
    return hashlib.md5(name.encode()).hexdigest()[:24].upper()


class Project:
    def __init__(self):
        self.objects = {}

    def add(self, ident, isa, /, **fields):
        self.objects[key(ident)] = {"isa": isa, **fields}
        return key(ident)

    def configurations(self, owner, settings, per_flavor=False):
        ids = [self.add(f"{owner}/{flavor}", "XCBuildConfiguration", name=flavor,
                        buildSettings={**settings, **(extra if per_flavor else {})}) for flavor, extra in FLAVORS.items()]
        return self.add(f"{owner}/configurations", "XCConfigurationList", buildConfigurations=ids,
                        defaultConfigurationIsVisible="0", defaultConfigurationName="Release")

    def dependency(self, owner, needed):
        proxy = self.add(f"{owner}>{needed}/proxy", "PBXContainerItemProxy", containerPortal=key("project"), proxyType="1",
                         remoteGlobalIDString=key(needed), remoteInfo=needed)
        return self.add(f"{owner}>{needed}", "PBXTargetDependency", target=key(needed), targetProxy=proxy)


def text(value, depth=0):
    pad = "\t" * (depth + 1)
    if isinstance(value, dict):
        return "{\n" + "".join(f"{pad}{k if k.isalnum() else text(k)} = {text(v, depth + 1)};\n" for k, v in value.items()) + "\t" * depth + "}"
    if isinstance(value, list):
        return "(" + ", ".join(text(v, depth) for v in value) + ")"
    return f'"{value}"'


def build():
    project = Project()
    folders = sorted({folder for target in TARGETS.values() for folder in target[3]})
    for folder in folders:
        project.add(f"folder {folder}", "PBXFileSystemSynchronizedRootGroup", path=folder, sourceTree="<group>")

    for name, (product, kind, file_type, sources, needs, settings) in TARGETS.items():
        file = project.add(product, "PBXFileReference", explicitFileType=file_type, includeInIndex="0", path=product, sourceTree="BUILT_PRODUCTS_DIR")
        phases = [project.add(f"{name}/{phase}", f"PBX{phase}BuildPhase", buildActionMask=ALL_FILES, files=[], runOnlyForDeploymentPostprocessing="0")
                  for phase in ("Sources", "Frameworks", "Resources")]
        if name == "Cyclamen":
            widget = project.add("embedded widgets", "PBXBuildFile", fileRef=key("CyclamenWidgets.appex"), settings={"ATTRIBUTES": ["RemoveHeadersOnCopy"]})
            phases.append(project.add("embed", "PBXCopyFilesBuildPhase", name="Embed Foundation Extensions", buildActionMask=ALL_FILES,
                                      dstPath="", dstSubfolderSpec="13", files=[widget], runOnlyForDeploymentPostprocessing="0"))
        project.add(name, "PBXNativeTarget", name=name, productName=name, productReference=file, productType=f"com.apple.product-type.{kind}",
                    buildPhases=phases, buildRules=[], buildConfigurationList=project.configurations(name, {**EVERY_TARGET, **settings}),
                    dependencies=[project.dependency(name, need) for need in needs],
                    fileSystemSynchronizedGroups=[key(f"folder {folder}") for folder in sources])

    products = project.add("products", "PBXGroup", name="Products", children=[key(t[0]) for t in TARGETS.values()], sourceTree="<group>")
    main = project.add("main group", "PBXGroup", children=[key(f"folder {f}") for f in folders] + [products], sourceTree="<group>")
    project.add("project", "PBXProject", attributes={"LastUpgradeCheck": "2600", "TargetAttributes": {
        key(t): {"TestTargetID": key("Cyclamen")} for t in ("CyclamenTests", "CyclamenUITests")}},
        buildConfigurationList=project.configurations("project", WHOLE_PROJECT, per_flavor=True), compatibilityVersion="Xcode 16.0",
        developmentRegion="en", knownRegions=["en", "Base", "es-MX", "pt-BR", "ja", "de", "fr", "es", "it", "ko", "zh-Hant", "ar"], mainGroup=main, productRefGroup=products,
        projectDirPath="", projectRoot="", targets=[key(t) for t in TARGETS])
    return {"archiveVersion": "1", "classes": {}, "objectVersion": "77", "objects": project.objects, "rootObject": key("project")}


def scheme():
    def reference(target):
        return (f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{key(target)}" BuildableName="{TARGETS[target][0]}" '
                f'BlueprintName="{target}" ReferencedContainer="container:Cyclamen.xcodeproj"/>')
    tests = "".join(f'<TestableReference skipped="NO">{reference(t)}</TestableReference>' for t in ("CyclamenTests", "CyclamenUITests"))
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="2600" version="1.7">
<BuildAction buildImplicitDependencies="YES"><BuildActionEntries>
<BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{reference("Cyclamen")}</BuildActionEntry>
</BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" shouldUseLaunchSchemeArgsEnv="YES"><Testables>{tests}</Testables></TestAction>
<LaunchAction buildConfiguration="Debug"><BuildableProductRunnable>{reference("Cyclamen")}</BuildableProductRunnable>
<StoreKitConfigurationFileReference identifier="../../TestStore/Cyclamen.storekit"/></LaunchAction>
<ArchiveAction buildConfiguration="Release"/>
</Scheme>
'''


if __name__ == "__main__":
    schemes = PROJECT / "xcshareddata" / "xcschemes"
    schemes.mkdir(parents=True, exist_ok=True)
    (PROJECT / "project.pbxproj").write_text("// !$*UTF8*$!\n" + text(build()) + "\n")
    (schemes / "Cyclamen.xcscheme").write_text(scheme())
