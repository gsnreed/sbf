import SwiftUI

struct StatisticsView: View {
    @Environment(AppModel.self) private var model
    @State private var confirmReset = false

    var body: some View {
        let stats = model.statistics

        ScrollView {
            VStack(spacing: 24) {
                overview(stats)
                bins(stats)
                ExamTrendSection(results: model.progress.examResults)
                topics
                resetSection
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Statistik")
        .confirmationDialog("Gesamten Lernfortschritt zurücksetzen?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Fortschritt zurücksetzen", role: .destructive) {
                withAnimation { model.resetProgress() }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Alle Fragen kommen zurück nach „Unbeantwortet“ und alle Statistiken werden gelöscht. Die Merkliste bleibt erhalten. Das kann nicht rückgängig gemacht werden.")
        }
    }

    private func overview(_ stats: LearningStatistics) -> some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Übersicht", systemImage: "gauge.with.dots.needle.67percent")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                StatTile(title: "Fragen gesamt", value: "\(stats.totalQuestions)", systemImage: "books.vertical.fill", tint: Theme.ocean)
                StatTile(title: "Versuche gesamt", value: "\(stats.totalAttempts)", systemImage: "hand.tap.fill", tint: Theme.navy)
                StatTile(title: "Trefferquote", value: stats.accuracy?.percentText ?? "–", systemImage: "target", tint: Theme.correct)
                StatTile(title: "Gesamtfortschritt", value: stats.masteryProgress.percentText, systemImage: "sailboat.fill", tint: Theme.turquoise)
                StatTile(title: "Richtige Antworten", value: "\(stats.totalCorrect)", systemImage: "checkmark.circle.fill", tint: Theme.correct)
                StatTile(title: "Falsche Antworten", value: "\(stats.totalIncorrect)", systemImage: "xmark.circle.fill", tint: Theme.wrong)
            }
        }
    }

    private func bins(_ stats: LearningStatistics) -> some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Lernfächer", systemImage: "tray.2.fill")
            VStack(spacing: 14) {
                BinDistributionBar(statistics: stats, height: 14)
                ForEach(LearningBin.allCases) { bin in
                    HStack(spacing: 10) {
                        Image(systemName: bin.systemImage)
                            .foregroundStyle(bin.color)
                            .frame(width: 24)
                        Text(bin.title)
                            .font(.subheadline)
                            .foregroundStyle(Theme.primaryText)
                        Spacer()
                        Text("\(stats.count(in: bin))")
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(Theme.primaryText)
                        Text(stats.fraction(in: bin).percentText)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Theme.secondaryText)
                            .frame(width: 48, alignment: .trailing)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .nauticalCard()
        }
    }

    private var topics: some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Nach Thema", systemImage: "list.bullet.rectangle.fill")
            VStack(spacing: 0) {
                ForEach(Array(model.topics.enumerated()), id: \.element) { index, topic in
                    let topicStats = model.statistics(forTopic: topic)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline) {
                            Label(topic, systemImage: Theme.icon(forTopic: topic))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.primaryText)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 8)
                            Text(topicStats.masteryProgress.percentText)
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(Theme.accent)
                                .fixedSize()
                        }
                        BinDistributionBar(statistics: topicStats, height: 8)
                        Text("\(topicStats.answeredQuestions)/\(topicStats.totalQuestions) beantwortet · \(topicStats.masteredQuestions) gemeistert · Trefferquote \(topicStats.accuracy?.percentText ?? "–")")
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                    }
                    .padding(.vertical, 12)
                    if index < model.topics.count - 1 {
                        Divider()
                    }
                }
            }
            .nauticalCard(padding: 16)
        }
    }

    private var resetSection: some View {
        VStack(spacing: 8) {
            Button(role: .destructive) {
                confirmReset = true
            } label: {
                Label("Fortschritt zurücksetzen", systemImage: "arrow.counterclockwise")
                    .font(.headline)
                    .foregroundStyle(Theme.wrong)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.wrong.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            if model.skippedQuestionCount > 0 {
                Text("\(model.skippedQuestionCount) ungültige Einträge in der Fragendatenbank wurden übersprungen.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
            }
        }
    }
}

private struct StatTile: View {
    let title: String
    let value: String
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(tint)
            Text(value)
                .font(.title2.weight(.bold).monospacedDigit())
                .foregroundStyle(Theme.primaryText)
                .contentTransition(.numericText())
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .nauticalCard(padding: 14)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        StatisticsView()
    }
    .environment(AppModel.preview())
}
