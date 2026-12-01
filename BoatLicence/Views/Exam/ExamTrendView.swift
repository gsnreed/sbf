import Charts
import SwiftUI

/// "Verlauf" section: score per simulation as a line chart, with a short summary.
/// Shown on the exam page and in the statistics.
struct ExamTrendSection: View {
    let results: [ExamResult]

    var body: some View {
        VStack(spacing: 12) {
            SectionHeader(title: "Verlauf der Simulationen", systemImage: "chart.line.uptrend.xyaxis")
            if results.count >= 2 {
                ExamTrendCard(results: results)
            } else {
                HStack(spacing: 12) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.title3)
                        .foregroundStyle(Theme.secondaryText)
                    Text(results.isEmpty
                         ? "Mach eine Prüfungssimulation, um hier deinen Verlauf zu sehen."
                         : "Ab der zweiten Simulation siehst du hier, wie sich deine Ergebnisse entwickeln.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                    Spacer(minLength: 0)
                }
                .nauticalCard(padding: 14)
            }
        }
    }
}

struct ExamTrendCard: View {
    let results: [ExamResult]
    /// `nil` = all exam papers.
    @State private var paper: String? = nil

    var body: some View {
        let titles = ExamTrend.paperTitles(in: results)
        let trend = ExamTrend(results: results, paperTitle: paper)

        VStack(alignment: .leading, spacing: 14) {
            if titles.count > 1 {
                Picker("Prüfungsbogen", selection: $paper) {
                    Text("Alle").tag(String?.none)
                    ForEach(titles, id: \.self) { title in
                        Text(ExamTrend.shortTitle(title)).tag(String?.some(title))
                    }
                }
                .pickerStyle(.segmented)
            }

            summary(trend)

            chart(trend, showsLegend: titles.count > 1 && paper == nil)

            HStack(spacing: 14) {
                legendDot(Theme.correct, "bestanden")
                legendDot(Theme.wrong, "nicht bestanden")
                if trend.points.contains(where: { $0.passed == nil }) {
                    legendDot(Theme.secondaryText, "ohne Bewertung")
                }
            }
            .font(.caption)
            .foregroundStyle(Theme.secondaryText)
        }
        .nauticalCard()
    }

    // MARK: Summary

    private func summary(_ trend: ExamTrend) -> some View {
        HStack(spacing: 10) {
            SummaryValue(title: "Versuche", value: "\(trend.points.count)")
            SummaryValue(title: "Bestanden", value: "\(trend.passedCount)")
            SummaryValue(
                title: "Ø letzte \(min(5, trend.points.count))",
                value: trend.recentAverage.map(Self.percent) ?? "–"
            )
            if let change = trend.change {
                SummaryValue(title: "Tendenz", value: Self.signed(change), tint: Self.tint(for: change))
            }
        }
    }

    // MARK: Chart

    private func chart(_ trend: ExamTrend, showsLegend: Bool) -> some View {
        Chart {
            ForEach(trend.points) { point in
                LineMark(
                    x: .value("Versuch", point.attempt),
                    y: .value("Richtig", point.percent)
                )
                .foregroundStyle(by: .value("Bogen", ExamTrend.shortTitle(point.paperTitle)))
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                PointMark(
                    x: .value("Versuch", point.attempt),
                    y: .value("Richtig", point.percent)
                )
                .foregroundStyle(Self.colour(for: point.passed))
                .symbolSize(70)
                .accessibilityLabel("Versuch \(point.attempt), \(ExamTrend.shortTitle(point.paperTitle))")
                .accessibilityValue("\(Self.percent(point.percent)) richtig, \(Self.verdict(point.passed))")
            }
        }
        .chartForegroundStyleScale(["See": Theme.ocean, "Binnen": Theme.turquoise])
        .chartLegend(showsLegend ? .visible : .hidden)
        .chartYScale(domain: 0.0...100.0)
        .chartXScale(domain: 1...max(2, trend.points.last?.attempt ?? 2))
        .chartYAxis {
            AxisMarks(position: .leading, values: [0.0, 25.0, 50.0, 75.0, 100.0]) { value in
                AxisGridLine()
                AxisValueLabel {
                    Text("\(Int(value.as(Double.self) ?? 0)) %")
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: trend.axisTicks()) { value in
                AxisValueLabel {
                    Text("\(value.as(Int.self) ?? 0).")
                }
            }
        }
        .frame(height: 200)
        .padding(.top, 4)
    }

    private func legendDot(_ colour: Color, _ label: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(colour).frame(width: 9, height: 9)
            Text(label)
        }
    }

    // MARK: Formatting

    static func percent(_ value: Double) -> String {
        "\(Int(value.rounded())) %"
    }

    static func signed(_ change: Double) -> String {
        let rounded = Int(change.rounded())
        if rounded > 0 { return "▲ \(rounded) %" }
        if rounded < 0 { return "▼ \(-rounded) %" }
        return "= 0 %"
    }

    static func tint(for change: Double) -> Color {
        let rounded = Int(change.rounded())
        return rounded > 0 ? Theme.correct : rounded < 0 ? Theme.wrong : Theme.secondaryText
    }

    static func colour(for passed: Bool?) -> Color {
        switch passed {
        case .some(true): return Theme.correct
        case .some(false): return Theme.wrong
        case .none: return Theme.secondaryText
        }
    }

    static func verdict(_ passed: Bool?) -> String {
        switch passed {
        case .some(true): return "bestanden"
        case .some(false): return "nicht bestanden"
        case .none: return "ohne Bewertung"
        }
    }
}

private struct SummaryValue: View {
    let title: String
    let value: String
    var tint: Color = Theme.primaryText

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let now = Date()
    let results: [ExamResult] = [(21, 30, true), (19, 23, true), (24, 30, true), (16, 23, false), (20, 30, false), (14, 23, false)]
        .enumerated()
        .map { index, value in
            ExamResult(
                id: UUID(), date: now.addingTimeInterval(Double(-index) * 86_400), licenceTitle: "See + Binnen AM",
                paperTitle: value.1 == 30 ? "Prüfungsbogen See" : "Prüfungsbogen Binnen",
                parts: [ExamPartResult(title: "Teil", correct: value.0, total: value.1, passMark: value.2 ? 0 : value.1)],
                notSimulated: [], secondsUsed: 1800, timeLimitSeconds: 3600
            )
        }
    return ScrollView {
        ExamTrendSection(results: results).padding()
    }
    .background(Theme.background)
}
