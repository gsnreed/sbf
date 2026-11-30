import SwiftUI

enum HomeRoute: Hashable {
    case topics
    case topic(String)
    case statistics
    case bookmarks
}

struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let stats = model.statistics

        ScrollView {
            VStack(spacing: 24) {
                HomeHeader(statistics: stats)

                VStack(spacing: 28) {
                    if let saved = model.progress.savedSession {
                        ResumeCard(saved: saved)
                    }
                    binsSection(stats)
                    modesSection
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(for: HomeRoute.self) { route in
            switch route {
            case .topics: TopicListView()
            case .topic(let topic): TopicQuestionsView(topic: topic)
            case .statistics: StatisticsView()
            case .bookmarks: BookmarksView()
            }
        }
    }

    private func binsSection(_ stats: LearningStatistics) -> some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Learning Bins", systemImage: "tray.2.fill")
            ForEach(LearningBin.allCases) { bin in
                BinCard(bin: bin, count: stats.count(in: bin), total: stats.totalQuestions) {
                    model.startSession(.bin(bin))
                }
            }
        }
    }

    private var modesSection: some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Learning Modes", systemImage: "safari.fill")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                NavigationLink(value: HomeRoute.topics) {
                    ModeTile(
                        title: "By Topic",
                        subtitle: "\(model.topics.count) topics · search",
                        systemImage: "list.bullet.rectangle.fill",
                        tint: Theme.ocean
                    )
                }
                .buttonStyle(PressableCardStyle())

                Button {
                    model.startSession(.sequential)
                } label: {
                    ModeTile(
                        title: "1 to End",
                        subtitle: "All \(model.questions.count) in order",
                        systemImage: "arrow.right.to.line",
                        tint: Theme.navy
                    )
                }
                .buttonStyle(PressableCardStyle())

                Button {
                    model.startSession(.random)
                } label: {
                    ModeTile(
                        title: "Random",
                        subtitle: "Shuffled, no repeats",
                        systemImage: "shuffle",
                        tint: Theme.turquoise
                    )
                }
                .buttonStyle(PressableCardStyle())

                NavigationLink(value: HomeRoute.bookmarks) {
                    ModeTile(
                        title: "Bookmarks",
                        subtitle: "\(model.progress.bookmarks.count) saved",
                        systemImage: "bookmark.fill",
                        tint: Theme.sandAccent
                    )
                }
                .buttonStyle(PressableCardStyle())
            }

            NavigationLink(value: HomeRoute.statistics) {
                HStack(spacing: 14) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 44, height: 44)
                        .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Detailed Statistics")
                            .font(.headline)
                            .foregroundStyle(Theme.primaryText)
                        Text("Progress by topic and bin")
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondaryText)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.secondaryText)
                }
                .nauticalCard(padding: 14)
            }
            .buttonStyle(PressableCardStyle())
        }
    }
}

// MARK: - Header

private struct HomeHeader: View {
    let statistics: LearningStatistics

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Label("Boat Licence", systemImage: "sailboat.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.sand)
                    Text("Ready to set sail?")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                NavigationLink(value: HomeRoute.statistics) {
                    Image(systemName: "chart.pie.fill")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.14), in: Circle())
                }
                .accessibilityLabel("Statistics")
            }

            HStack(spacing: 20) {
                ZStack {
                    ProgressRing(progress: statistics.masteryProgress, lineWidth: 11)
                    VStack(spacing: 0) {
                        Text(statistics.masteryProgress.percentText)
                            .font(.title2.weight(.bold).monospacedDigit())
                        Text("progress")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.75))
                    }
                    .foregroundStyle(.white)
                }
                .frame(width: 110, height: 110)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Overall learning progress \(statistics.masteryProgress.percentText)")

                Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 14) {
                    GridRow {
                        HeaderStat(value: "\(statistics.totalQuestions)", label: "Questions")
                        HeaderStat(value: "\(statistics.answeredQuestions)", label: "Answered")
                    }
                    GridRow {
                        HeaderStat(value: statistics.accuracy?.percentText ?? "–", label: "Success rate")
                        HeaderStat(value: "\(statistics.masteredQuestions)", label: "Mastered")
                    }
                }
            }

            BinDistributionBar(statistics: statistics, emptyColor: .white.opacity(0.18))
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 52)
        .background(alignment: .bottom) {
            ZStack(alignment: .bottom) {
                Theme.headerGradient
                AnimatedWaves(color: Theme.background)
                    .frame(height: 34)
            }
            .ignoresSafeArea(edges: .top)
        }
    }
}

private struct HeaderStat: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(.white)
                .contentTransition(.numericText())
            Text(label)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.75))
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        HomeView()
    }
    .environment(AppModel.preview())
}
