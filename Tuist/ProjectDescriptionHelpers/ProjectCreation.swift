//
//  ProjectCreation.swift
//  BuddiesIOSManifests
//
//  Created by Anıl Taşkıran on 15.05.2025.
//

import ProjectDescription

public extension Project {
    /// A feature module: one static library, plus a `<Name>Tests` unit test bundle when `hasTests` is set.
    /// Tests live in `<Name>Module/Tests`.
    static func module(
        name: String,
        dependencies: [Module],
        hasResources: Bool = false,
        hasTests: Bool = false
    ) -> Project {
        var targets: [Target] = [
            .target(
                name: name,
                destinations: .iOS,
                product: .staticLibrary,
                productName: name,
                bundleId: "com.swiftbuddies.\(name.lowercased())",
                deploymentTargets: .iOS("17.0"),
                sources: [
                    "\(name)Module/Sources/**"
                ],
                resources: hasResources ? ["\(name)Module/Resources/**"] : [],
                dependencies: dependencies.compactMap({ $0.targetDependency }))
        ]

        if hasTests {
            targets.append(
                .target(
                    name: "\(name)Tests",
                    destinations: .iOS,
                    product: .unitTests,
                    bundleId: "com.swiftbuddies.\(name.lowercased()).tests",
                    deploymentTargets: .iOS("17.0"),
                    sources: ["\(name)Module/Tests/**"],
                    dependencies: [.target(name: name)]
                )
            )
        }

        return Project(
            name: name,
            organizationName: "Buddies",
            packages: dependencies.compactMap(\.package),
            targets: targets
        )
    }
}
