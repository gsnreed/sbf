import SwiftUI

/// The questions of one topic. Tap a question to practise the topic starting from it.
struct TopicQuestionsView: View {
    let topic: String
    @Environment(AppModel.self) private var model
    @State private var searchText = ""

    var body: some View {
        let topicQuestions = model.questions(inTopic: topic)
        let filtered = model.search(searchText, in: topicQuestions)

        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    BinDistributionBar(statistics: model.statistics(forTopic: topic))
                    Button {
                        model.startSession(.topic(topic))
                    } label: {
                        Label("Alle \(topicQuestions.count) üben", systemImage: "play.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
                .padding(.vertical, 6)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
            }

            if filtered.isEmpty {
                ContentUnavailableView.search(text: searchText)
                    .listRowBackground(Color.clear)
            } else {
                Section("Fragen") {
                    ForEach(filtered) { question in
                        Button {
                            model.startSession(.topic(topic), startingAt: question.id)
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
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(Question.shortTopicName(topic))
        .searchable(text: $searchText, prompt: "Nummer oder Text in \(topic)")
    }
}
