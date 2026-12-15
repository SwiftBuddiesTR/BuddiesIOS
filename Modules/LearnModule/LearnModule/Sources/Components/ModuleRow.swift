//
//  ModuleRow.swift
//  Learn
//

import SwiftUI

struct ModuleRow: View {
    let module: LearningModule
    @ObservedObject private var progress = LearnProgress.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(module.title)
                    .font(.headline)
                Spacer()
                LevelBadge(level: module.level)
            }
            if !module.summary.isEmpty {
                Text(module.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            ModuleStats(
                lessonCount: module.lessonCount,
                minutes: module.estimatedMinutes,
                completed: progress.completedCount(in: module)
            )
        }
        .padding(.vertical, 4)
    }
}
