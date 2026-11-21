//
//  ModuleRow.swift
//  Learn
//

import SwiftUI

struct ModuleRow: View {
    let module: LearningModule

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
            ModuleStats(lessonCount: module.lessonCount, minutes: module.estimatedMinutes)
        }
        .padding(.vertical, 4)
    }
}
