import SwiftUI

struct BookmarksView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let bookmarked = model.bookmarkedQuestions

        Group {
            if bookmarked.isEmpty {
                ContentUnavailableView(
                    "Noch keine Fragen gemerkt",
                    systemImage: "bookmark",
                    description: Text("Tippe beim Beantworten auf das Lesezeichen-Symbol, um eine Frage hier zu speichern.")
                )
            } else {
                List {
                    Section {
                        Button {
                            model.startSession(.bookmarks)
                        } label: {
                            Label("Merkliste üben (\(bookmarked.count))", systemImage: "play.fill")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                    }

                    Section("Gemerkte Fragen") {
                        ForEach(bookmarked) { question in
                            Button {
                                model.startSession(.bookmarks, startingAt: question.id)
                            } label: {
                                QuestionRow(
                                    question: question,
                                    bin: model.progress.bin(for: question.id),
                                    isBookmarked: true
                                )
                            }
                            .listRowBackground(Theme.card)
                            .swipeActions {
                                Button(role: .destructive) {
                                    model.progress.toggleBookmark(question.id)
                                } label: {
                                    Label("Entfernen", systemImage: "bookmark.slash")
                                }
                            }
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Merkliste")
    }
}
