import SwiftUI

/// Hosts navigation and presents sessions full-screen above everything else,
/// so a session can be started from any screen.
struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model

        NavigationStack {
            if let error = model.loadError, model.questions.isEmpty {
                DatabaseErrorView(message: error)
            } else {
                HomeView()
            }
        }
        .tint(Theme.accent)
        .fullScreenCover(item: $model.activeSession) { session in
            SessionContainerView(session: session)
                .environment(model)
        }
        .fullScreenCover(item: $model.activeExam) { exam in
            ExamContainerView(exam: exam)
                .environment(model)
        }
        .sheet(item: $model.emptyNotice) { notice in
            EmptyNoticeSheet(notice: notice)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }
}

struct EmptyNoticeSheet: View {
    let notice: EmptyNotice
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 8) {
            Spacer(minLength: 0)
            EmptyStateView(title: notice.title, message: notice.message, systemImage: notice.systemImage)
            Button("Verstanden") { dismiss() }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 24)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background.ignoresSafeArea())
    }
}

struct DatabaseErrorView: View {
    let message: String

    var body: some View {
        EmptyStateView(
            title: "Fragendatenbank nicht verfügbar",
            message: message + "\n\nPrüfe, ob questions.json zum App-Target gehört und gültiges JSON enthält.",
            systemImage: "exclamationmark.triangle.fill"
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background.ignoresSafeArea())
    }
}

#Preview {
    RootView()
        .environment(AppModel.preview())
        .environment(SupportStore())
        .environment(FundingTracker())
}
