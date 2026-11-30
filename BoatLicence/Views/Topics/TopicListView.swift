import SwiftUI

/// All topics, plus a global search by question number or text.
struct TopicListView: View {
    @Environment(AppModel.self) private var model
    @State private var searchText = ""

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        List {
            if isSearching {
                searchResults
            } else {
                Section {
                    ForEach(model.topics, id: \.self) { topic in
                        NavigationLink(value: HomeRoute.topic(topic)) {
                            TopicRow(topic: topic, statistics: model.statistics(forTopic: topic))
                        }
                        .listRowBackground(Theme.card)
                    }
                } footer: {
                    Text("\(model.questions.count) questions in \(model.topics.count) topics")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Topics")
        .searchable(text: $searchText, prompt: "Question number or text")
    }

    @ViewBuilder
    private var searchResults: some View {
        let results = model.search(searchText)
        if results.isEmpty {
            ContentUnavailableView.search(text: searchText)
                .listRowBackground(Color.clear)
        } else {
            Section("\(results.count) \(results.count == 1 ? "result" : "results")") {
                ForEach(results) { question in
                    Button {
                        model.startSession(.topic(question.topic), startingAt: question.id)
                    } label: {
                        QuestionRow(
                            question: question,
                            bin: model.progress.bin(for: question.id),
                            isBookmarked: model.progress.isBookmarked(question.id)
                        )
                    }
                    .listRowBackground(Theme.card)
                }
            }
        }
    }
}

private struct TopicRow: View {
    let topic: String
    let statistics: LearningStatistics

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: Theme.icon(forTopic: topic))
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .frame(width: 42, height: 42)
                .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(topic)
                        .font(.headline)
                        .foregroundStyle(Theme.primaryText)
                    Spacer()
                    Text("\(statistics.totalQuestions) \(statistics.totalQuestions == 1 ? "question" : "questions")")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
                BinDistributionBar(statistics: statistics, height: 6)
                Text("\(statistics.masteredQuestions) mastered · \(statistics.masteryProgress.percentText) progress")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        TopicListView()
    }
    .environment(AppModel.preview())
}
