import ProjectDescription
import Foundation
import ProjectDescriptionHelpers

// Kept out of git: export these before `tuist generate` (see supabase/README.md).
// Without them the app still builds and runs, but Learn, Map and Profile can't load.
let supabaseURL = Environment.supabaseUrl.getString(default: "")
let supabasePublishableKey = Environment.supabasePublishableKey.getString(default: "")

let project = Project(
    name: "Buddies",
    packages: [Module.supabase, Module.markdownUI].compactMap(\.package),
    targets: [
        .target(
            name: "SwiftBuddiesIOS",
            destinations: .iOS,
            product: .app,
            bundleId: "com.dogukaank.SwiftBuddiesIOS",
            deploymentTargets: .iOS("17.0"),
            infoPlist: .extendingDefault(
                with: [
                    "CFBundleShortVersionString": "0.0.1",
                    "CFBundleVersion": "1",
                    "UIMainStoryboardFile": "",
                    "UILaunchStoryboardName": "LaunchScreen",
                    "SUPABASE_URL": .string(supabaseURL),
                    "SUPABASE_PUBLISHABLE_KEY": .string(supabasePublishableKey),
                    // Off while Buddies shares its Supabase project: logins would be shared with the other app.
                    "SUPABASE_APPLE_ENABLED": false,
                    // Turn on after configuring the Google provider in Supabase (see supabase/README.md).
                    "SUPABASE_GOOGLE_ENABLED": false,
                    "NSLocationWhenInUseUsageDescription": "Your location is needed to provide location-based features.",
                    "NSCameraUsageDescription": "Camera is needed to take photos.",
                    "CFBundleURLTypes": [
                        ["CFBundleURLSchemes": ["swiftbuddies"]]
                    ],
                    "ITSAppUsesNonExemptEncryption": false
                ]
            ),
            sources: ["SwiftBuddiesIOS/Sources/**"],
            resources: ["SwiftBuddiesIOS/Resources/**"],
            entitlements: .dictionary(
                [
                    "com.apple.developer.applesignin" : ["Default"]
                ]
            ),
            dependencies: [
                Module.buddiesNetwork.targetDependency,
                Module.design.targetDependency,
                Module.account.targetDependency,
                Module.login.targetDependency,
                Module.onboarding.targetDependency,
                Module.learn.targetDependency,
                Module.map.targetDependency,
                Module.profile.targetDependency,
                Module.contributors.targetDependency,
                Module.localization.targetDependency,
                Module.core.targetDependency,
                Module.network.targetDependency,
                // Link native SwiftPM products once, in the app; the modules are static libraries.
                Module.supabase.targetDependency,
                Module.markdownUI.targetDependency,
            ]
        ),
        Module.localicationCodegen,
        Module.colorPaletteCodegen
    ]
)

//let scriptsModule = Target.target(
//    name: "Scripts",
//    destinations: .macOS,
//    product: .staticFramework,
//    productName: "Scripts",
//    bundleId: "com.swiftbuddies.scripts",
//    deploymentTargets: nil,
//    infoPlist: nil,
//
//    sources: ["SwiftBuddiesIOS/Targets/ScriptsModule/**"],
//    resources: nil,
//    copyFiles: nil,
//    headers: nil,
//    entitlements: nil,
//    scripts: [],
//    dependencies: [.target(localicationCodegen)],
//    settings: nil,
//    coreDataModels: [],
//    environmentVariables: [:],
//    launchArguments: [],
//    additionalFiles: [],
//    buildRules: [],
//    mergedBinaryType: .automatic,
//    mergeable: false
//)
