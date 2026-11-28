//
//  LearnModule.swift
//  BuddiesIOSManifests
//

import Foundation
import ProjectDescription
import ProjectDescriptionHelpers

let project = Project.module(
    name: "Learn",
    dependencies: [
        .core,
        .design,
        .network,
        .supabase,
        .markdownUI
    ],
    hasTests: true
)
