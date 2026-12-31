#!/usr/bin/env python3
"""Generate TwistyTimer.xcodeproj (objectVersion 56) + shared scheme linking local TwistyTimerCore package."""

import hashlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP_DIR = ROOT / "TwistyTimerApp"
PROJ_DIR = ROOT / "TwistyTimer.xcodeproj"
SCHEME_DIR = PROJ_DIR / "xcshareddata" / "xcschemes"


def uid(key: str) -> str:
    return hashlib.sha1(key.encode("utf-8")).hexdigest()[:24].upper()


def collect_swift_files():
    return sorted(
        p.relative_to(ROOT).as_posix()
        for p in (APP_DIR / "Sources").rglob("*.swift")
    )


def generate():
    PROJ_DIR.mkdir(parents=True, exist_ok=True)
    SCHEME_DIR.mkdir(parents=True, exist_ok=True)

    swift_files = collect_swift_files()
    assert swift_files, "No Swift files found in TwistyTimerApp/Sources"

    # IDs
    proj_id = uid("PROJECT")
    main_group_id = uid("MAIN_GROUP")
    app_group_id = uid("APP_GROUP")
    sources_group_id = uid("SOURCES_GROUP")
    resources_group_id = uid("RESOURCES_GROUP")
    fonts_group_id = uid("FONTS_GROUP")
    products_group_id = uid("PRODUCTS_GROUP")
    frameworks_group_id = uid("FRAMEWORKS_GROUP")

    target_id = uid("TARGET_TWISTYTIMER")
    product_ref_id = uid("PRODUCT_TWISTYTIMER_APP")
    sources_phase_id = uid("PHASE_SOURCES")
    frameworks_phase_id = uid("PHASE_FRAMEWORKS")
    resources_phase_id = uid("PHASE_RESOURCES")

    pkg_ref_id = uid("PKG_REF_CORE")
    pkg_prod_id = uid("PKG_PROD_CORE")
    pkg_build_file_id = uid("BF_PKG_CORE")

    assets_ref_id = uid("REF_ASSETS")
    assets_bf_id = uid("BF_ASSETS")
    plist_ref_id = uid("REF_INFO_PLIST")
    privacy_ref_id = uid("REF_PRIVACY_MANIFEST")
    privacy_bf_id = uid("BF_PRIVACY_MANIFEST")

    font_refs = []
    font_bfs = []
    for fname in ["Quicksand_Medium.ttf", "Quicksand_Bold.ttf"]:
        ref_id = uid(f"REF_FONT_{fname}")
        bf_id = uid(f"BF_FONT_{fname}")
        font_refs.append((ref_id, fname))
        font_bfs.append((bf_id, ref_id, fname))

    swift_refs = []
    swift_bfs = []
    for rel in swift_files:
        ref_id = uid(f"REF_SWIFT_{rel}")
        bf_id = uid(f"BF_SWIFT_{rel}")
        name = Path(rel).name
        swift_refs.append((ref_id, rel, name))
        swift_bfs.append((bf_id, ref_id, name))

    proj_cfg_list_id = uid("CFG_LIST_PROJECT")
    proj_cfg_debug_id = uid("CFG_PROJECT_DEBUG")
    proj_cfg_release_id = uid("CFG_PROJECT_RELEASE")
    tgt_cfg_list_id = uid("CFG_LIST_TARGET")
    tgt_cfg_debug_id = uid("CFG_TARGET_DEBUG")
    tgt_cfg_release_id = uid("CFG_TARGET_RELEASE")

    # Build PBX sections
    out = []
    out.append("// !$*UTF8*$!")
    out.append("{")
    out.append("\tarchiveVersion = 1;")
    out.append("\tclasses = {")
    out.append("\t};")
    out.append("\tobjectVersion = 56;")
    out.append("\tobjects = {")

    # PBXBuildFile
    out.append("\n/* Begin PBXBuildFile section */")
    for bf_id, ref_id, name in swift_bfs:
        out.append(f"\t\t{bf_id} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {ref_id} /* {name} */; }};")
    out.append(f"\t\t{assets_bf_id} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {assets_ref_id} /* Assets.xcassets */; }};")
    out.append(f"\t\t{privacy_bf_id} /* PrivacyInfo.xcprivacy in Resources */ = {{isa = PBXBuildFile; fileRef = {privacy_ref_id} /* PrivacyInfo.xcprivacy */; }};")
    for bf_id, ref_id, fname in font_bfs:
        out.append(f"\t\t{bf_id} /* {fname} in Resources */ = {{isa = PBXBuildFile; fileRef = {ref_id} /* {fname} */; }};")
    out.append(f"\t\t{pkg_build_file_id} /* TwistyTimerCore in Frameworks */ = {{isa = PBXBuildFile; productRef = {pkg_prod_id} /* TwistyTimerCore */; }};")
    out.append("/* End PBXBuildFile section */")

    # PBXFileReference
    out.append("\n/* Begin PBXFileReference section */")
    out.append(f"\t\t{product_ref_id} /* TwistyTimer.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = TwistyTimer.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
    out.append(f"\t\t{assets_ref_id} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = \"<group>\"; }};")
    out.append(f"\t\t{plist_ref_id} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = \"<group>\"; }};")
    out.append(f"\t\t{privacy_ref_id} /* PrivacyInfo.xcprivacy */ = {{isa = PBXFileReference; lastKnownFileType = text.xml; path = PrivacyInfo.xcprivacy; sourceTree = \"<group>\"; }};")
    for ref_id, fname in font_refs:
        out.append(f"\t\t{ref_id} /* {fname} */ = {{isa = PBXFileReference; lastKnownFileType = file; path = {fname}; sourceTree = \"<group>\"; }};")
    for ref_id, rel, name in swift_refs:
        rel_to_root = rel
        out.append(f"\t\t{ref_id} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; name = {name}; path = {rel_to_root}; sourceTree = SOURCE_ROOT; }};")
    out.append("/* End PBXFileReference section */")

    # PBXFrameworksBuildPhase
    out.append("\n/* Begin PBXFrameworksBuildPhase section */")
    out.append(f"""\t\t{frameworks_phase_id} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t\t{pkg_build_file_id} /* TwistyTimerCore in Frameworks */,
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")
    out.append("/* End PBXFrameworksBuildPhase section */")

    # PBXGroup
    out.append("\n/* Begin PBXGroup section */")
    out.append(f"""\t\t{main_group_id} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{app_group_id} /* TwistyTimerApp */,
\t\t\t\t{frameworks_group_id} /* Frameworks */,
\t\t\t\t{products_group_id} /* Products */,
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};""")
    out.append(f"""\t\t{app_group_id} /* TwistyTimerApp */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{sources_group_id} /* Sources */,
\t\t\t\t{resources_group_id} /* Resources */,
\t\t\t);
\t\t\tpath = TwistyTimerApp;
\t\t\tsourceTree = "<group>";
\t\t}};""")
    swift_children = "\n".join(f"\t\t\t\t{ref_id} /* {name} */," for ref_id, _, name in swift_refs)
    out.append(f"""\t\t{sources_group_id} /* Sources */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{swift_children}
\t\t\t);
\t\t\tname = Sources;
\t\t\tsourceTree = "<group>";
\t\t}};""")
    font_children = "\n".join(f"\t\t\t\t{ref_id} /* {fname} */," for ref_id, fname in font_refs)
    out.append(f"""\t\t{fonts_group_id} /* Fonts */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{font_children}
\t\t\t);
\t\t\tpath = Fonts;
\t\t\tsourceTree = "<group>";
\t\t}};""")
    out.append(f"""\t\t{resources_group_id} /* Resources */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{assets_ref_id} /* Assets.xcassets */,
\t\t\t\t{plist_ref_id} /* Info.plist */,
\t\t\t\t{privacy_ref_id} /* PrivacyInfo.xcprivacy */,
\t\t\t\t{fonts_group_id} /* Fonts */,
\t\t\t);
\t\t\tpath = Resources;
\t\t\tsourceTree = "<group>";
\t\t}};""")
    out.append(f"""\t\t{frameworks_group_id} /* Frameworks */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t);
\t\t\tname = Frameworks;
\t\t\tsourceTree = "<group>";
\t\t}};""")
    out.append(f"""\t\t{products_group_id} /* Products */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{product_ref_id} /* TwistyTimer.app */,
\t\t\t);
\t\t\tname = Products;
\t\t\tsourceTree = "<group>";
\t\t}};""")
    out.append("/* End PBXGroup section */")

    # PBXNativeTarget
    out.append("\n/* Begin PBXNativeTarget section */")
    out.append(f"""\t\t{target_id} /* TwistyTimer */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {tgt_cfg_list_id} /* Build configuration list for PBXNativeTarget "TwistyTimer" */;
\t\t\tbuildPhases = (
\t\t\t\t{sources_phase_id} /* Sources */,
\t\t\t\t{frameworks_phase_id} /* Frameworks */,
\t\t\t\t{resources_phase_id} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = TwistyTimer;
\t\t\tpackageProductDependencies = (
\t\t\t\t{pkg_prod_id} /* TwistyTimerCore */,
\t\t\t);
\t\t\tproductName = TwistyTimer;
\t\t\tproductReference = {product_ref_id} /* TwistyTimer.app */;
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};""")
    out.append("/* End PBXNativeTarget section */")

    # PBXProject
    out.append("\n/* Begin PBXProject section */")
    out.append(f"""\t\t{proj_id} /* Project object */ = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastSwiftUpdateCheck = 1600;
\t\t\t\tLastUpgradeCheck = 1600;
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{target_id} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;
\t\t\t\t\t}};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {proj_cfg_list_id} /* Build configuration list for PBXProject "TwistyTimer" */;
\t\t\tcompatibilityVersion = "Xcode 14.0";
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {main_group_id};
\t\t\tpackageReferences = (
\t\t\t\t{pkg_ref_id} /* XCLocalSwiftPackageReference "TwistyTimerCore" */,
\t\t\t);
\t\t\tproductRefGroup = {products_group_id} /* Products */;
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{target_id} /* TwistyTimer */,
\t\t\t);
\t\t}};""")
    out.append("/* End PBXProject section */")

    # PBXResourcesBuildPhase
    font_res_entries = "\n".join(f"\t\t\t\t{bf_id} /* {fname} in Resources */," for bf_id, _, fname in font_bfs)
    out.append("\n/* Begin PBXResourcesBuildPhase section */")
    out.append(f"""\t\t{resources_phase_id} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t\t{assets_bf_id} /* Assets.xcassets in Resources */,
\t\t\t\t{privacy_bf_id} /* PrivacyInfo.xcprivacy in Resources */,
{font_res_entries}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")
    out.append("/* End PBXResourcesBuildPhase section */")

    # PBXSourcesBuildPhase
    src_entries = "\n".join(f"\t\t\t\t{bf_id} /* {name} in Sources */," for bf_id, _, name in swift_bfs)
    out.append("\n/* Begin PBXSourcesBuildPhase section */")
    out.append(f"""\t\t{sources_phase_id} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{src_entries}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")
    out.append("/* End PBXSourcesBuildPhase section */")

    # XCBuildConfiguration
    out.append("\n/* Begin XCBuildConfiguration section */")
    out.append(f"""\t\t{proj_cfg_debug_id} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tENABLE_TESTABILITY = YES;
\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t}};
\t\t\tname = Debug;
\t\t}};""")
    out.append(f"""\t\t{proj_cfg_release_id} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
\t\t\t\tENABLE_NS_ASSERTIONS = NO;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tVALIDATE_PRODUCT = YES;
\t\t\t}};
\t\t\tname = Release;
\t\t}};""")
    for cfg_id, cfg_name in [(tgt_cfg_debug_id, "Debug"), (tgt_cfg_release_id, "Release")]:
        out.append(f"""\t\t{cfg_id} /* {cfg_name} */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 60;
\t\t\t\tDEVELOPMENT_TEAM = 93MVVMTGHK;
\t\t\t\tGENERATE_INFOPLIST_FILE = NO;
\t\t\t\tINFOPLIST_FILE = TwistyTimerApp/Resources/Info.plist;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 4.7.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.akopian.twistytimerport;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
\t\t\t\tSUPPORTS_MACCATALYST = NO;
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t}};
\t\t\tname = {cfg_name};
\t\t}};""")
    out.append("/* End XCBuildConfiguration section */")

    # XCConfigurationList
    out.append("\n/* Begin XCConfigurationList section */")
    out.append(f"""\t\t{proj_cfg_list_id} /* Build configuration list for PBXProject "TwistyTimer" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{proj_cfg_debug_id} /* Debug */,
\t\t\t\t{proj_cfg_release_id} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};""")
    out.append(f"""\t\t{tgt_cfg_list_id} /* Build configuration list for PBXNativeTarget "TwistyTimer" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{tgt_cfg_debug_id} /* Debug */,
\t\t\t\t{tgt_cfg_release_id} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};""")
    out.append("/* End XCConfigurationList section */")

    # XCLocalSwiftPackageReference
    out.append("\n/* Begin XCLocalSwiftPackageReference section */")
    out.append(f"""\t\t{pkg_ref_id} /* XCLocalSwiftPackageReference "TwistyTimerCore" */ = {{
\t\t\tisa = XCLocalSwiftPackageReference;
\t\t\trelativePath = TwistyTimerCore;
\t\t}};""")
    out.append("/* End XCLocalSwiftPackageReference section */")

    # XCSwiftPackageProductDependency
    out.append("\n/* Begin XCSwiftPackageProductDependency section */")
    out.append(f"""\t\t{pkg_prod_id} /* TwistyTimerCore */ = {{
\t\t\tisa = XCSwiftPackageProductDependency;
\t\t\tpackage = {pkg_ref_id} /* XCLocalSwiftPackageReference "TwistyTimerCore" */;
\t\t\tproductName = TwistyTimerCore;
\t\t}};""")
    out.append("/* End XCSwiftPackageProductDependency section */")

    out.append("\t};")
    out.append(f"\trootObject = {proj_id} /* Project object */;")
    out.append("}")

    pbxproj = PROJ_DIR / "project.pbxproj"
    pbxproj.write_text("\n".join(out) + "\n", encoding="utf-8")
    print(f"Wrote {pbxproj} with {len(swift_files)} Swift source files.")

    scheme = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1600"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{target_id}"
               BuildableName = "TwistyTimer.app"
               BlueprintName = "TwistyTimer"
               ReferencedContainer = "container:TwistyTimer.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{target_id}"
            BuildableName = "TwistyTimer.app"
            BlueprintName = "TwistyTimer"
            ReferencedContainer = "container:TwistyTimer.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""
    scheme_path = SCHEME_DIR / "TwistyTimer.xcscheme"
    scheme_path.write_text(scheme, encoding="utf-8")
    print(f"Wrote {scheme_path}")


if __name__ == "__main__":
    generate()
