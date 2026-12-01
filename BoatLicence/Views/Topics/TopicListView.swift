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
                    Text("\(model.questions.count) Fragen in \(model.topics.count) Themen · Quelle: [www.elwis.de](https://www.elwis.de)")
                        .tint(Theme.accent)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Themen")
        .searchable(text: $searchText, prompt: "Fragennummer oder Text")
    }

    @ViewBuilder
    private var searchResults: some View {
        let results = model.search(searchText)
        if results.isEmpty {
            ContentUnavailableView.search(text: searchText)
                .listRowBackground(Color.clear)
        } else {
            Section("\(results.count) Treffer") {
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
                HStack(alignment: .firstTextBaseline) {
                    // Full topic name, wrapping onto a second line instead of being cut off.
                    Text(topic)
                        .font(.headline)
                        .foregroundStyle(Theme.primaryText)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    Text("\(statistics.totalQuestions) \(statistics.totalQuestions == 1 ? "Frage" : "Fragen")")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                        .fixedSize()
                }
                BinDistributionBar(statistics: statistics, height: 6)
                Text("\(statistics.masteredQuestions) gemeistert · \(statistics.masteryProgress.percentText) Fortschritt")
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
