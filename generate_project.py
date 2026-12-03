#!/usr/bin/env python3
import os
import uuid
import hashlib

def make_id(seed: str) -> str:
    h = hashlib.md5(seed.encode('utf-8')).hexdigest().upper()
    return h[:24]

app_files = [
    "FitnessWidgets/AppIntents/FitnessAppIntents.swift"
]
for root, dirs, files in os.walk("FitnessApp"):
    for f in files:
        if f.endswith(".swift"):
            app_files.append(os.path.join(root, f))
app_files.sort()

widget_files = [
    "FitnessApp/Models/SharedActivityAttributes.swift"
]
for root, dirs, files in os.walk("FitnessWidgets"):
    for f in files:
        if f.endswith(".swift"):
            widget_files.append(os.path.join(root, f))
widget_files.sort()

project_dir = os.path.dirname(os.path.abspath(__file__))
xcode_dir = os.path.join(project_dir, "FitnessApp.xcodeproj")
os.makedirs(xcode_dir, exist_ok=True)
pbxproj_path = os.path.join(xcode_dir, "project.pbxproj")

# Unique IDs
proj_id = make_id("PROJECT")
main_group_id = make_id("MAIN_GROUP")
app_target_id = make_id("APP_TARGET")
widget_target_id = make_id("WIDGET_TARGET")
app_sources_id = make_id("APP_SOURCES")
app_resources_id = make_id("APP_RESOURCES")
widget_sources_id = make_id("WIDGET_SOURCES")
widget_resources_id = make_id("WIDGET_RESOURCES")
app_product_id = make_id("APP_PRODUCT")
widget_product_id = make_id("WIDGET_PRODUCT")
products_group_id = make_id("PRODUCTS_GROUP")
target_dependency_id = make_id("TARGET_DEP")
container_item_proxy_id = make_id("CONTAINER_PROXY")
embed_extensions_id = make_id("EMBED_EXTENSIONS")
embed_widget_build_file_id = make_id("EMBED_WIDGET_BUILD_FILE")

# Map of file path -> (file_ref_id, build_file_id_app, build_file_id_widget)
file_table = {}
for path in sorted(list(set(app_files + widget_files))):
    f_ref = make_id(f"REF_{path}")
    b_app = make_id(f"BAPP_{path}") if path in app_files else None
    b_wid = make_id(f"BWID_{path}") if path in widget_files else None
    file_table[path] = {
        "ref": f_ref,
        "build_app": b_app,
        "build_widget": b_wid,
        "filename": os.path.basename(path),
        "path": path
    }

assets_ref_id = make_id("ASSETS_REF")
assets_build_id = make_id("ASSETS_BUILD")

lines = []
lines.append("// !$*UTF8*$!")
lines.append("{")
lines.append("\tarchiveVersion = 1;")
lines.append("\tclasses = {")
lines.append("\t};")
lines.append("\tobjectVersion = 56;")
lines.append("\tobjects = {")

# PBXBuildFile
lines.append("\n/* Begin PBXBuildFile section */")
for p, data in file_table.items():
    if data["build_app"]:
        lines.append(f"\t\t{data['build_app']} /* {data['filename']} in Sources */ = {{isa = PBXBuildFile; fileRef = {data['ref']} /* {data['filename']} */; }};")
    if data["build_widget"]:
        lines.append(f"\t\t{data['build_widget']} /* {data['filename']} in Sources */ = {{isa = PBXBuildFile; fileRef = {data['ref']} /* {data['filename']} */; }};")
lines.append(f"\t\t{assets_build_id} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {assets_ref_id} /* Assets.xcassets */; }};")
lines.append(f"\t\t{embed_widget_build_file_id} /* FitnessWidgets.appex in Embed App Extensions */ = {{isa = PBXBuildFile; fileRef = {widget_product_id} /* FitnessWidgets.appex */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};")
lines.append("/* End PBXBuildFile section */")

# PBXContainerItemProxy
lines.append("\n/* Begin PBXContainerItemProxy section */")
lines.append(f"\t\t{container_item_proxy_id} /* PBXContainerItemProxy */ = {{")
lines.append(f"\t\t\tisa = PBXContainerItemProxy;")
lines.append(f"\t\t\tcontainerPortal = {proj_id} /* Project object */;")
lines.append(f"\t\t\tproxyType = 1;")
lines.append(f"\t\t\tremoteGlobalIDString = {widget_target_id};")
lines.append(f"\t\t\tremoteInfo = FitnessWidgets;")
lines.append(f"\t\t}};")
lines.append("/* End PBXContainerItemProxy section */")

# PBXCopyFilesBuildPhase
lines.append("\n/* Begin PBXCopyFilesBuildPhase section */")
lines.append(f"\t\t{embed_extensions_id} /* Embed App Extensions */ = {{")
lines.append("\t\t\tisa = PBXCopyFilesBuildPhase;")
lines.append("\t\t\tbuildActionMask = 2147483647;")
lines.append("\t\t\tdstPath = \"\";")
lines.append("\t\t\tdstSubfolderSpec = 13;")
lines.append("\t\t\tfiles = (")
lines.append(f"\t\t\t\t{embed_widget_build_file_id} /* FitnessWidgets.appex in Embed App Extensions */,")
lines.append("\t\t\t);")
lines.append("\t\t\tname = \"Embed App Extensions\";")
lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
lines.append("\t\t};")
lines.append("/* End PBXCopyFilesBuildPhase section */")

# PBXFileReference
lines.append("\n/* Begin PBXFileReference section */")
for p, data in file_table.items():
    lines.append(f"\t\t{data['ref']} /* {data['filename']} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = \"{data['path']}\"; sourceTree = \"<group>\"; }};")
lines.append(f"\t\t{assets_ref_id} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = \"FitnessApp/Assets.xcassets\"; sourceTree = \"<group>\"; }};")
lines.append(f"\t\t{app_product_id} /* FitnessApp.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = FitnessApp.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
lines.append(f"\t\t{widget_product_id} /* FitnessWidgets.appex */ = {{isa = PBXFileReference; explicitFileType = \"wrapper.app-extension\"; includeInIndex = 0; path = FitnessWidgets.appex; sourceTree = BUILT_PRODUCTS_DIR; }};")
lines.append("/* End PBXFileReference section */")

# PBXGroup
lines.append("\n/* Begin PBXGroup section */")
lines.append(f"\t\t{main_group_id} = {{")
lines.append("\t\t\tisa = PBXGroup;")
lines.append("\t\t\tchildren = (")
for p, data in file_table.items():
    lines.append(f"\t\t\t\t{data['ref']} /* {data['filename']} */,")
lines.append(f"\t\t\t\t{assets_ref_id} /* Assets.xcassets */,")
lines.append(f"\t\t\t\t{products_group_id} /* Products */,")
lines.append("\t\t\t);")
lines.append("\t\t\tsourceTree = \"<group>\";")
lines.append("\t\t};")

lines.append(f"\t\t{products_group_id} /* Products */ = {{")
lines.append("\t\t\tisa = PBXGroup;")
lines.append("\t\t\tchildren = (")
lines.append(f"\t\t\t\t{app_product_id} /* FitnessApp.app */,")
lines.append(f"\t\t\t\t{widget_product_id} /* FitnessWidgets.appex */,")
lines.append("\t\t\t);")
lines.append("\t\t\tname = Products;")
lines.append("\t\t\tsourceTree = \"<group>\";")
lines.append("\t\t};")
lines.append("/* End PBXGroup section */")

# PBXNativeTarget
lines.append("\n/* Begin PBXNativeTarget section */")
# App Target
lines.append(f"\t\t{app_target_id} /* FitnessApp */ = {{")
lines.append("\t\t\tisa = PBXNativeTarget;")
lines.append(f"\t\t\tbuildConfigurationList = {make_id('APP_CONFIG_LIST')} /* Build configuration list for PBXNativeTarget \"FitnessApp\" */;")
lines.append("\t\t\tbuildPhases = (")
lines.append(f"\t\t\t\t{app_sources_id} /* Sources */,")
lines.append(f"\t\t\t\t{app_resources_id} /* Resources */,")
lines.append(f"\t\t\t\t{embed_extensions_id} /* Embed App Extensions */,")
lines.append("\t\t\t);")
lines.append("\t\t\tbuildRules = (")
lines.append("\t\t\t);")
lines.append("\t\t\tdependencies = (")
lines.append(f"\t\t\t\t{target_dependency_id} /* PBXTargetDependency */,")
lines.append("\t\t\t);")
lines.append("\t\t\tname = FitnessApp;")
lines.append("\t\t\tproductName = FitnessApp;")
lines.append(f"\t\t\tproductReference = {app_product_id} /* FitnessApp.app */;")
lines.append("\t\t\tproductType = \"com.apple.product-type.application\";")
lines.append("\t\t};")

# Widget Target
lines.append(f"\t\t{widget_target_id} /* FitnessWidgets */ = {{")
lines.append("\t\t\tisa = PBXNativeTarget;")
lines.append(f"\t\t\tbuildConfigurationList = {make_id('WIDGET_CONFIG_LIST')} /* Build configuration list for PBXNativeTarget \"FitnessWidgets\" */;")
lines.append("\t\t\tbuildPhases = (")
lines.append(f"\t\t\t\t{widget_sources_id} /* Sources */,")
lines.append(f"\t\t\t\t{widget_resources_id} /* Resources */,")
lines.append("\t\t\t);")
lines.append("\t\t\tbuildRules = (")
lines.append("\t\t\t);")
lines.append("\t\t\tdependencies = (")
lines.append("\t\t\t);")
lines.append("\t\t\tname = FitnessWidgets;")
lines.append("\t\t\tproductName = FitnessWidgets;")
lines.append(f"\t\t\tproductReference = {widget_product_id} /* FitnessWidgets.appex */;")
lines.append("\t\t\tproductType = \"com.apple.product-type.app-extension\";")
lines.append("\t\t};")
lines.append("/* End PBXNativeTarget section */")

# PBXProject
lines.append("\n/* Begin PBXProject section */")
lines.append(f"\t\t{proj_id} /* Project object */ = {{")
lines.append("\t\t\tisa = PBXProject;")
lines.append("\t\t\tattributes = {")
lines.append("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
lines.append("\t\t\t\tLastSwiftUpdateCheck = 1500;")
lines.append("\t\t\t\tLastUpgradeCheck = 1500;")
lines.append("\t\t\t\tTargetAttributes = {")
lines.append(f"\t\t\t\t\t{app_target_id} = {{")
lines.append("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
lines.append("\t\t\t\t\t\tDevelopmentTeam = C28DDTX8UL;")
lines.append("\t\t\t\t\t\tProvisioningStyle = Automatic;")
lines.append("\t\t\t\t\t};")
lines.append(f"\t\t\t\t\t{widget_target_id} = {{")
lines.append("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
lines.append("\t\t\t\t\t\tDevelopmentTeam = C28DDTX8UL;")
lines.append("\t\t\t\t\t\tProvisioningStyle = Automatic;")
lines.append("\t\t\t\t\t};")
lines.append("\t\t\t\t};")
lines.append("\t\t\t};")
lines.append(f"\t\t\tbuildConfigurationList = {make_id('PROJ_CONFIG_LIST')} /* Build configuration list for PBXProject \"FitnessApp\" */;")
lines.append("\t\t\tcompatibilityVersion = \"Xcode 14.0\";")
lines.append("\t\t\tdevelopmentRegion = en;")
lines.append("\t\t\thasScannedForEncodings = 0;")
lines.append("\t\t\tknownRegions = (")
lines.append("\t\t\t\ten,")
lines.append("\t\t\t\tBase,")
lines.append("\t\t\t);")
lines.append(f"\t\t\tmainGroup = {main_group_id};")
lines.append(f"\t\t\tproductRefGroup = {products_group_id} /* Products */;")
lines.append("\t\t\tprojectDirPath = \"\";")
lines.append("\t\t\tprojectRoot = \"\";")
lines.append("\t\t\ttargets = (")
lines.append(f"\t\t\t\t{app_target_id} /* FitnessApp */,")
lines.append(f"\t\t\t\t{widget_target_id} /* FitnessWidgets */,")
lines.append("\t\t\t);")
lines.append("\t\t};")
lines.append("/* End PBXProject section */")

# PBXResourcesBuildPhase
lines.append("\n/* Begin PBXResourcesBuildPhase section */")
lines.append(f"\t\t{app_resources_id} /* Resources */ = {{")
lines.append("\t\t\tisa = PBXResourcesBuildPhase;")
lines.append("\t\t\tbuildActionMask = 2147483647;")
lines.append("\t\t\tfiles = (")
lines.append(f"\t\t\t\t{assets_build_id} /* Assets.xcassets in Resources */,")
lines.append("\t\t\t);")
lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
lines.append("\t\t};")
lines.append(f"\t\t{widget_resources_id} /* Resources */ = {{")
lines.append("\t\t\tisa = PBXResourcesBuildPhase;")
lines.append("\t\t\tbuildActionMask = 2147483647;")
lines.append("\t\t\tfiles = (")
lines.append("\t\t\t);")
lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
lines.append("\t\t};")
lines.append("/* End PBXResourcesBuildPhase section */")

# PBXSourcesBuildPhase
lines.append("\n/* Begin PBXSourcesBuildPhase section */")
lines.append(f"\t\t{app_sources_id} /* Sources */ = {{")
lines.append("\t\t\tisa = PBXSourcesBuildPhase;")
lines.append("\t\t\tbuildActionMask = 2147483647;")
lines.append("\t\t\tfiles = (")
for p, data in file_table.items():
    if data["build_app"]:
        lines.append(f"\t\t\t\t{data['build_app']} /* {data['filename']} in Sources */,")
lines.append("\t\t\t);")
lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
lines.append("\t\t};")

lines.append(f"\t\t{widget_sources_id} /* Sources */ = {{")
lines.append("\t\t\tisa = PBXSourcesBuildPhase;")
lines.append("\t\t\tbuildActionMask = 2147483647;")
lines.append("\t\t\tfiles = (")
for p, data in file_table.items():
    if data["build_widget"]:
        lines.append(f"\t\t\t\t{data['build_widget']} /* {data['filename']} in Sources */,")
lines.append("\t\t\t);")
lines.append("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
lines.append("\t\t};")
lines.append("/* End PBXSourcesBuildPhase section */")

# PBXTargetDependency
lines.append("\n/* Begin PBXTargetDependency section */")
lines.append(f"\t\t{target_dependency_id} /* PBXTargetDependency */ = {{")
lines.append("\t\t\tisa = PBXTargetDependency;")
lines.append(f"\t\t\ttarget = {widget_target_id} /* FitnessWidgets */;")
lines.append(f"\t\t\ttargetProxy = {container_item_proxy_id} /* PBXContainerItemProxy */;")
lines.append("\t\t};")
lines.append("/* End PBXTargetDependency section */")

# XCBuildConfiguration
lines.append("\n/* Begin XCBuildConfiguration section */")

# Project configurations
lines.append(f"\t\t{make_id('PROJ_DEBUG')} /* Debug */ = {{")
lines.append("\t\t\tisa = XCBuildConfiguration;")
lines.append("\t\t\tbuildSettings = {")
lines.append("\t\t\t\tSDKROOT = iphoneos;")
lines.append("\t\t\t\tSUPPORTED_PLATFORMS = \"iphonesimulator iphoneos\";")
lines.append("\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;")
lines.append("\t\t\t\tSWIFT_VERSION = 5.0;")
lines.append("\t\t\t\tTARGETED_DEVICE_FAMILY = \"1\";")
lines.append("\t\t\t\tENABLE_PREVIEWS = YES;")
lines.append("\t\t\t};")
lines.append("\t\t\tname = Debug;")
lines.append("\t\t};")

lines.append(f"\t\t{make_id('PROJ_RELEASE')} /* Release */ = {{")
lines.append("\t\t\tisa = XCBuildConfiguration;")
lines.append("\t\t\tbuildSettings = {")
lines.append("\t\t\t\tSDKROOT = iphoneos;")
lines.append("\t\t\t\tSUPPORTED_PLATFORMS = \"iphonesimulator iphoneos\";")
lines.append("\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;")
lines.append("\t\t\t\tSWIFT_VERSION = 5.0;")
lines.append("\t\t\t\tTARGETED_DEVICE_FAMILY = \"1\";")
lines.append("\t\t\t};")
lines.append("\t\t\tname = Release;")
lines.append("\t\t};")

# App configurations
lines.append(f"\t\t{make_id('APP_DEBUG')} /* Debug */ = {{")
lines.append("\t\t\tisa = XCBuildConfiguration;")
lines.append("\t\t\tbuildSettings = {")
lines.append("\t\t\t\tSDKROOT = iphoneos;")
lines.append("\t\t\t\tSUPPORTED_PLATFORMS = \"iphonesimulator iphoneos\";")
lines.append("\t\t\t\tSUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO;")
lines.append("\t\t\t\tSUPPORTS_MACCATALYST = NO;")
lines.append("\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;")
lines.append("\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;")
lines.append("\t\t\t\tINFOPLIST_FILE = FitnessApp/Info.plist;")
lines.append("\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.bhuvan.fitness.app;")
lines.append("\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";")
lines.append("\t\t\t\tSWIFT_VERSION = 5.0;")
lines.append("\t\t\t\tGENERATE_INFOPLIST_FILE = NO;")
lines.append("\t\t\t\tTARGETED_DEVICE_FAMILY = \"1\";")
lines.append("\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;")
lines.append("\t\t\t\tDEVELOPMENT_TEAM = C28DDTX8UL;")
lines.append("\t\t\t\tCODE_SIGN_STYLE = Automatic;")
lines.append("\t\t\t\tCODE_SIGN_IDENTITY = \"Apple Development\";")
lines.append("\t\t\t};")
lines.append("\t\t\tname = Debug;")
lines.append("\t\t};")

lines.append(f"\t\t{make_id('APP_RELEASE')} /* Release */ = {{")
lines.append("\t\t\tisa = XCBuildConfiguration;")
lines.append("\t\t\tbuildSettings = {")
lines.append("\t\t\t\tSDKROOT = iphoneos;")
lines.append("\t\t\t\tSUPPORTED_PLATFORMS = \"iphonesimulator iphoneos\";")
lines.append("\t\t\t\tSUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO;")
lines.append("\t\t\t\tSUPPORTS_MACCATALYST = NO;")
lines.append("\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;")
lines.append("\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;")
lines.append("\t\t\t\tINFOPLIST_FILE = FitnessApp/Info.plist;")
lines.append("\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.bhuvan.fitness.app;")
lines.append("\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";")
lines.append("\t\t\t\tSWIFT_VERSION = 5.0;")
lines.append("\t\t\t\tGENERATE_INFOPLIST_FILE = NO;")
lines.append("\t\t\t\tTARGETED_DEVICE_FAMILY = \"1\";")
lines.append("\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;")
lines.append("\t\t\t\tDEVELOPMENT_TEAM = C28DDTX8UL;")
lines.append("\t\t\t\tCODE_SIGN_STYLE = Automatic;")
lines.append("\t\t\t\tCODE_SIGN_IDENTITY = \"Apple Development\";")
lines.append("\t\t\t};")
lines.append("\t\t\tname = Release;")
lines.append("\t\t};")

# Widget configurations
lines.append(f"\t\t{make_id('WIDGET_DEBUG')} /* Debug */ = {{")
lines.append("\t\t\tisa = XCBuildConfiguration;")
lines.append("\t\t\tbuildSettings = {")
lines.append("\t\t\t\tSDKROOT = iphoneos;")
lines.append("\t\t\t\tSUPPORTED_PLATFORMS = \"iphonesimulator iphoneos\";")
lines.append("\t\t\t\tSUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO;")
lines.append("\t\t\t\tSUPPORTS_MACCATALYST = NO;")
lines.append("\t\t\t\tINFOPLIST_FILE = FitnessWidgets/Info.plist;")
lines.append("\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.bhuvan.fitness.app.widgets;")
lines.append("\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";")
lines.append("\t\t\t\tSWIFT_VERSION = 5.0;")
lines.append("\t\t\t\tGENERATE_INFOPLIST_FILE = NO;")
lines.append("\t\t\t\tTARGETED_DEVICE_FAMILY = \"1\";")
lines.append("\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;")
lines.append("\t\t\t\tDEVELOPMENT_TEAM = C28DDTX8UL;")
lines.append("\t\t\t\tCODE_SIGN_STYLE = Automatic;")
lines.append("\t\t\t\tCODE_SIGN_IDENTITY = \"Apple Development\";")
lines.append("\t\t\t};")
lines.append("\t\t\tname = Debug;")
lines.append("\t\t};")

lines.append(f"\t\t{make_id('WIDGET_RELEASE')} /* Release */ = {{")
lines.append("\t\t\tisa = XCBuildConfiguration;")
lines.append("\t\t\tbuildSettings = {")
lines.append("\t\t\t\tSDKROOT = iphoneos;")
lines.append("\t\t\t\tSUPPORTED_PLATFORMS = \"iphonesimulator iphoneos\";")
lines.append("\t\t\t\tSUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO;")
lines.append("\t\t\t\tSUPPORTS_MACCATALYST = NO;")
lines.append("\t\t\t\tINFOPLIST_FILE = FitnessWidgets/Info.plist;")
lines.append("\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.bhuvan.fitness.app.widgets;")
lines.append("\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";")
lines.append("\t\t\t\tSWIFT_VERSION = 5.0;")
lines.append("\t\t\t\tGENERATE_INFOPLIST_FILE = NO;")
lines.append("\t\t\t\tTARGETED_DEVICE_FAMILY = \"1\";")
lines.append("\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;")
lines.append("\t\t\t\tDEVELOPMENT_TEAM = C28DDTX8UL;")
lines.append("\t\t\t\tCODE_SIGN_STYLE = Automatic;")
lines.append("\t\t\t\tCODE_SIGN_IDENTITY = \"Apple Development\";")
lines.append("\t\t\t};")
lines.append("\t\t\tname = Release;")
lines.append("\t\t};")

lines.append("/* End XCBuildConfiguration section */")

# XCConfigurationList
lines.append("\n/* Begin XCConfigurationList section */")
lines.append(f"\t\t{make_id('PROJ_CONFIG_LIST')} /* Build configuration list for PBXProject \"FitnessApp\" */ = {{")
lines.append("\t\t\tisa = XCConfigurationList;")
lines.append("\t\t\tbuildConfigurations = (")
lines.append(f"\t\t\t\t{make_id('PROJ_DEBUG')} /* Debug */,")
lines.append(f"\t\t\t\t{make_id('PROJ_RELEASE')} /* Release */,")
lines.append("\t\t\t);")
lines.append("\t\t\tdefaultConfigurationIsVisible = 0;")
lines.append("\t\t\tdefaultConfigurationName = Release;")
lines.append("\t\t};")

lines.append(f"\t\t{make_id('APP_CONFIG_LIST')} /* Build configuration list for PBXNativeTarget \"FitnessApp\" */ = {{")
lines.append("\t\t\tisa = XCConfigurationList;")
lines.append("\t\t\tbuildConfigurations = (")
lines.append(f"\t\t\t\t{make_id('APP_DEBUG')} /* Debug */,")
lines.append(f"\t\t\t\t{make_id('APP_RELEASE')} /* Release */,")
lines.append("\t\t\t);")
lines.append("\t\t\tdefaultConfigurationIsVisible = 0;")
lines.append("\t\t\tdefaultConfigurationName = Release;")
lines.append("\t\t};")

lines.append(f"\t\t{make_id('WIDGET_CONFIG_LIST')} /* Build configuration list for PBXNativeTarget \"FitnessWidgets\" */ = {{")
lines.append("\t\t\tisa = XCConfigurationList;")
lines.append("\t\t\tbuildConfigurations = (")
lines.append(f"\t\t\t\t{make_id('WIDGET_DEBUG')} /* Debug */,")
lines.append(f"\t\t\t\t{make_id('WIDGET_RELEASE')} /* Release */,")
lines.append("\t\t\t);")
lines.append("\t\t\tdefaultConfigurationIsVisible = 0;")
lines.append("\t\t\tdefaultConfigurationName = Release;")
lines.append("\t\t};")
lines.append("/* End XCConfigurationList section */")

lines.append("\t};")
lines.append(f"\trootObject = {proj_id} /* Project object */;")
lines.append("}")

with open(pbxproj_path, "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")

print(f"Successfully generated Xcode project at {pbxproj_path}")

