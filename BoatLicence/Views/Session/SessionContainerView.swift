import SwiftUI

/// Shows the question screen while a session runs and the summary once it is finished.
struct SessionContainerView: View {
    let session: LearningSession

    var body: some View {
        Group {
            if session.isFinished {
                SessionSummaryView(session: session)
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
            } else {
                QuestionScreen(session: session)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: session.isFinished)
    }
}
