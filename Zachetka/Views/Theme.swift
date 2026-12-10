import SwiftUI

/// Цвета предметов
enum Palette {
    static let colors: [Color] = [.blue, .green, .orange, .purple, .pink, .teal, .red, .indigo]

    static func color(_ index: Int) -> Color {
        let n = colors.count
        return colors[((index % n) + n) % n]
    }
}

func gradeColor(_ grade: Int) -> Color {
    switch grade {
    case 5: return .green
    case 4: return .blue
    case 3: return .orange
    default: return .red
    }
}

extension GoalStatus {
    var color: Color {
        switch self {
        case .reached: return .green
        case .possible: return .orange
        case .impossible: return .red
        }
    }

    var icon: String {
        switch self {
        case .reached: return "checkmark.circle.fill"
        case .possible: return "flag.fill"
        case .impossible: return "xmark.circle.fill"
        }
    }
}

extension StipendOverall {
    var color: Color {
        switch self {
        case .noData: return .gray
        case .achieved: return .green
        case .possible: return .orange
        case .lost: return .red
        }
    }

    var icon: String {
        switch self {
        case .noData: return "questionmark.circle.fill"
        case .achieved: return "checkmark.seal.fill"
        case .possible: return "hourglass"
        case .lost: return "exclamationmark.triangle.fill"
        }
    }
}
