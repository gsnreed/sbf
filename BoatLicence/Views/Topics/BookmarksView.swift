import SwiftUI

struct BookmarksView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let bookmarked = model.bookmarkedQuestions

        Group {
            if bookmarked.isEmpty {
                ContentUnavailableView(
                    "No Bookmarks Yet",
                    systemImage: "bookmark",
                    description: Text("Tap the bookmark icon while answering a question to save it here.")
                )
            } else {
                List {
                    Section {
                        Button {
                            model.startSession(.bookmarks)
                        } label: {
                            Label("Practise \(bookmarked.count) bookmarked", systemImage: "play.fill")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                    }

                    Section("Saved questions") {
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
                                    Label("Remove", systemImage: "bookmark.slash")
                                }
                            }
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Bookmarks")
    }
}
