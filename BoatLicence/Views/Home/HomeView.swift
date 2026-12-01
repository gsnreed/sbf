import SwiftUI

enum HomeRoute: Hashable {
    case topics
    case topic(String)
    case statistics
    case bookmarks
    case settings
    case exam
    case support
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
                    if let exam = model.progress.savedExam {
                        ExamResumeCard(saved: exam)
                    }
                    binsSection(stats)
                    modesSection
                    SupportCard()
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
            case .settings: SettingsView()
            case .exam: ExamIntroView()
            case .support: SupportView()
            }
        }
    }

    private func binsSection(_ stats: LearningStatistics) -> some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Lernfächer", systemImage: "tray.2.fill")
            ForEach(LearningBin.allCases) { bin in
                BinCard(bin: bin, count: stats.count(in: bin), total: stats.totalQuestions) {
                    model.startSession(.bin(bin))
                }
            }
        }
    }

    private var modesSection: some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Lernmodi", systemImage: "safari.fill")
            ExamCard()
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                NavigationLink(value: HomeRoute.topics) {
                    ModeTile(
                        title: "Nach Thema",
                        subtitle: "\(model.topics.count) Themen · Suche",
                        systemImage: "list.bullet.rectangle.fill",
                        tint: Theme.ocean
                    )
                }
                .buttonStyle(PressableCardStyle())

                Button {
                    model.startSession(.sequential)
                } label: {
                    ModeTile(
                        title: "1 bis Ende",
                        subtitle: "Alle \(model.questions.count) der Reihe nach",
                        systemImage: "arrow.right.to.line",
                        tint: Theme.navy
                    )
                }
                .buttonStyle(PressableCardStyle())

                Button {
                    model.startSession(.random)
                } label: {
                    ModeTile(
                        title: "Zufällig",
                        subtitle: "Gemischt, ohne Wiederholung",
                        systemImage: "shuffle",
                        tint: Theme.turquoise
                    )
                }
                .buttonStyle(PressableCardStyle())

                NavigationLink(value: HomeRoute.bookmarks) {
                    ModeTile(
                        title: "Merkliste",
                        subtitle: "\(model.progress.bookmarks.count) gemerkt",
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
                        Text("Detaillierte Statistik")
                            .font(.headline)
                            .foregroundStyle(Theme.primaryText)
                        Text("Fortschritt nach Thema und Fach")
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
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    NavigationLink(value: HomeRoute.settings) {
                        Label("Ziel: \(model.licence.target.title)", systemImage: "sailboat.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.sand)
                    }
                    .accessibilityHint("Öffnet die Einstellungen")
                    Text("Klar zum Ablegen?")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                HStack(spacing: 10) {
                    HeaderButton(route: .statistics, systemImage: "chart.pie.fill", label: "Statistik")
                    HeaderButton(route: .settings, systemImage: "gearshape.fill", label: "Einstellungen")
                }
            }

            HStack(spacing: 20) {
                ZStack {
                    ProgressRing(progress: statistics.masteryProgress, lineWidth: 11)
                    VStack(spacing: 0) {
                        Text(statistics.masteryProgress.percentText)
                            .font(.title2.weight(.bold).monospacedDigit())
                        Text("Fortschritt")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.75))
                    }
                    .foregroundStyle(.white)
                }
                .frame(width: 110, height: 110)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Gesamtfortschritt \(statistics.masteryProgress.percentText)")

                Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 14) {
                    GridRow {
                        HeaderStat(value: "\(statistics.totalQuestions)", label: "Fragen")
                        HeaderStat(value: "\(statistics.answeredQuestions)", label: "Beantwortet")
                    }
                    GridRow {
                        HeaderStat(value: statistics.accuracy?.percentText ?? "–", label: "Erfolgsquote")
                        HeaderStat(value: "\(statistics.masteredQuestions)", label: "Gemeistert")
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

private struct HeaderButton: View {
    let route: HomeRoute
    let systemImage: String
    let label: String

    var body: some View {
        NavigationLink(value: route) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.14), in: Circle())
        }
        .accessibilityLabel(label)
    }
}

/// Entry to the exam simulation, summarising the exam for the chosen licence.
private struct ExamCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationLink(value: HomeRoute.exam) {
            HStack(spacing: 14) {
                Image(systemName: "doc.text.fill")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 50, height: 50)
                    .background(Theme.accentGradient, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Prüfungssimulation")
                        .font(.headline)
                        .foregroundStyle(Theme.primaryText)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText)
            }
            .nauticalCard(padding: 14)
        }
        .buttonStyle(PressableCardStyle())
    }

    private var subtitle: String {
        let papers = model.examPapers
        guard !papers.isEmpty else { return "\(model.licence.target.title) · keine Prüfung erforderlich" }
        let questions = papers.reduce(0) { $0 + $1.simulatedQuestionCount }
        let minutes = papers.map { "\($0.minutes)" }.joined(separator: " + ")
        return "\(model.licence.target.title) · \(questions) Fragen · \(minutes) Min."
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
    .environment(SupportStore())
    .environment(FundingTracker())
}
