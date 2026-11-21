//
//  Module.swift
//  ProjectDescriptionHelpers
//
//  Created by Anıl Taşkıran on 15.05.2025.
//

import ProjectDescription

public let networkModule = TargetDependency.project(target: "Network",
                                                    path: .relativeToRoot("Modules/NetworkModule"))

public let coreModule = TargetDependency.project(target: "Core",
                                               path: .relativeToRoot("Modules/CoreModule"))

public let localizationModule = TargetDependency.project(target: "Localization",
                                                       path: .relativeToRoot("Modules/LocalizationModule"))

public let designModule = TargetDependency.project(target: "Design",
                                                 path: .relativeToRoot("Modules/DesignModule"))

public let accountModule = TargetDependency.project(target: "Account",
                                                  path: .relativeToRoot("Modules/AccountModule"))

public let onboardingModule = TargetDependency.project(target: "Onboarding",
                                                     path: .relativeToRoot("Modules/OnboardingModule"))

public let loginModule = TargetDependency.project(target: "Login",
                                                path: .relativeToRoot("Modules/LoginModule"))

public let feedModule = TargetDependency.project(target: "Feed",
                                               path: .relativeToRoot("Modules/FeedModule"))

public let learnModule = TargetDependency.project(target: "Learn",
                                                path: .relativeToRoot("Modules/LearnModule"))

public let mapModule = TargetDependency.project(target: "Map",
                                              path: .relativeToRoot("Modules/MapModule"))

public let profileModule = TargetDependency.project(target: "Profile",
                                                  path: .relativeToRoot("Modules/ProfileModule"))

public let contributorsModule = TargetDependency.project(target: "Contributors",
                                                       path: .relativeToRoot("Modules/ContributorsModule"))

public enum Module: String, CaseIterable {
    case core
    case localization
    case design
    case network
    case account
    case onboarding
    case login
    case feed
    case learn
    case map
    case profile
    case contributors
    case buddiesNetwork = "BuddiesNetwork"
    case supabase = "Supabase"
    case markdownUI = "MarkdownUI"

    public var targetDependency: TargetDependency {
        switch self {
        case .network:
            return networkModule
        case .core:
            return coreModule
        case .localization:
            return localizationModule
        case .design:
            return designModule
        case .account:
            return accountModule
        case .onboarding:
            return onboardingModule
        case .login:
            return loginModule
        case .feed:
            return feedModule
        case .learn:
            return learnModule
        case .map:
            return mapModule
        case .profile:
            return profileModule
        case .contributors:
            return contributorsModule
        case .buddiesNetwork:
            return .external(name: self.rawValue)
        case .supabase, .markdownUI:
            return .package(product: self.rawValue)
        }
    }

    /// Packages integrated through Xcode's native SwiftPM rather than Tuist's generated projects.
    /// Xcode tolerates packages that still declare iOS < 15; Tuist-generated package projects fail
    /// to build with Xcode 26+ in that case. Every project using one of these must list it in `packages`.
    public var package: Package? {
        switch self {
        case .supabase:
            return .remote(url: "https://github.com/supabase/supabase-swift.git", requirement: .upToNextMajor(from: "2.55.0"))
        case .markdownUI:
            return .remote(url: "https://github.com/gonzalezreal/swift-markdown-ui.git", requirement: .upToNextMajor(from: "2.4.1"))
        default:
            return nil
        }
    }
}
