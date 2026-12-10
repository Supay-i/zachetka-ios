import SwiftUI

/// Кольцо прогресса
struct ProgressRing: View {
    let progress: Double
    let color: Color
    var lineWidth: CGFloat = 10

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.18), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(progress, 0), 1)))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

/// Круглый значок с оценкой
struct GradeBadge: View {
    let grade: Int?

    var body: some View {
        Text(grade.map { String($0) } ?? "–")
            .font(.subheadline.bold())
            .foregroundColor(.white)
            .frame(width: 30, height: 30)
            .background(grade.map { gradeColor($0) } ?? Color.gray)
            .clipShape(Circle())
    }
}

/// Небольшая плитка с числом
struct StatTile: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.title3.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
}

/// Заглушка, когда данных ещё нет
struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String
    var primaryTitle: String? = nil
    var primaryAction: (() -> Void)? = nil
    var secondaryTitle: String? = nil
    var secondaryAction: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.system(size: 54))
                .foregroundColor(.accentColor)
            Text(title)
                .font(.title3.bold())
                .multilineTextAlignment(.center)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            if let primaryTitle = primaryTitle, let primaryAction = primaryAction {
                Button(action: primaryAction) {
                    Text(primaryTitle)
                        .frame(maxWidth: 260)
                }
                .buttonStyle(.borderedProminent)
                .padding(.top, 6)
            }
            if let secondaryTitle = secondaryTitle, let secondaryAction = secondaryAction {
                Button(secondaryTitle, action: secondaryAction)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
