//
//  LearnLabels.swift
//  Learn
//

import SwiftUI
import Localization

extension LearningModule.Level {
    var title: String {
        switch self {
        case .beginner: L.$learn_level_beginner.localized
        case .intermediate: L.$learn_level_intermediate.localized
        case .advanced: L.$learn_level_advanced.localized
        }
    }

    var color: Color {
        switch self {
        case .beginner: .green
        case .intermediate: .orange
        case .advanced: .red
        }
    }
}

struct LevelBadge: View {
    let level: LearningModule.Level

    var body: some View {
        Text(level.title)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .foregroundStyle(level.color)
            .background(level.color.opacity(0.15), in: Capsule())
    }
}

/// "3 · 12 min" with icons; avoids plural strings. Shows "1/3" once lessons are finished.
struct ModuleStats: View {
    let lessonCount: Int?
    let minutes: Int
    var completed: Int = 0

    var body: some View {
        HStack(spacing: 12) {
            if let lessonCount, completed > 0 {
                Label("\(completed)/\(lessonCount)", systemImage: "checkmark.circle")
                    .foregroundStyle(completed == lessonCount ? .green : .secondary)
            } else if let lessonCount {
                Label("\(lessonCount)", systemImage: "book.closed")
            }
            Label(L.$learn_minutes.format(minutes), systemImage: "clock")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .labelStyle(.titleAndIcon)
    }
}
