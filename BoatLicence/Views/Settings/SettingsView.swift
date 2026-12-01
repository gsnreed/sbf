import SwiftUI

/// Settings: which licence the user wants, which one they already hold, and what that means for
/// the theoretical exam and the questions to learn.
struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Form {
            licenceSection
            examSection
            scopeSection
            supportSection
            sourceSection
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Einstellungen")
    }

    // MARK: Licence choice

    private var licenceSection: some View {
        Section {
            Picker(selection: Binding(get: { model.licence.target }, set: { model.setTarget($0) })) {
                ForEach(TargetLicence.allCases) { target in
                    OptionLabel(title: target.title, subtitle: target.explanation).tag(target)
                }
            } label: {
                Label("Ich möchte machen", systemImage: "flag.checkered")
            }
            .pickerStyle(.navigationLink)

            Picker(selection: Binding(get: { model.licence.owned }, set: { model.setOwned($0) })) {
                ForEach(ExamTable.ownedOptions(for: model.licence.target)) { owned in
                    Text(owned.title).tag(owned)
                }
            } label: {
                Label("Ich besitze bereits", systemImage: "person.text.rectangle")
            }
            .pickerStyle(.navigationLink)
        } header: {
            Text("Sportbootführerschein")
        } footer: {
            Text("AM = unter Antriebsmaschine (Motor), S = unter Segel, AMS = beides. SKS = Sportküstenschifferschein.")
        }
        .listRowBackground(Theme.card)
    }

    // MARK: Exam overview

    @ViewBuilder
    private var examSection: some View {
        switch model.examOutcome {
        case .conversionOnly:
            Section("Deine theoretische Prüfung") {
                Label {
                    Text("Keine Prüfung erforderlich – der Führerschein wird umgeschrieben (Umschreibung bei der DSV-Zentrale).")
                } icon: {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.correct)
                }
            }
            .listRowBackground(Theme.card)
        case .exam(let requirement):
            Section {
                ForEach(ExamSection.allCases) { section in
                    if let count = requirement.sections[section] {
                        ExamRow(
                            title: section.title,
                            value: "\(count)",
                            note: section.catalogPart == nil ? "Kartenaufgabe, nicht in der App" : nil
                        )
                    } else if section == .segeln && requirement.sailingByConversion {
                        ExamRow(title: section.title, value: "–", note: "keine Prüfung erforderlich, Umschreibung")
                    }
                }
                if let block = requirement.withoutMotor {
                    ExamRow(
                        title: requirement.withoutMotorIncludesBasis
                            ? "Basis, Binnen und Segeln ohne Motorfragen"
                            : "Spezifische Fragen Binnen und Segeln ohne Motorfragen",
                        value: "\(block)",
                        note: nil
                    )
                }
                HStack {
                    Text("Fragen gesamt").font(.headline)
                    Spacer()
                    Text("\(requirement.totalQuestions)").font(.headline.monospacedDigit())
                }
                HStack {
                    Label("Prüfungszeit", systemImage: "clock")
                    Spacer()
                    Text(requirement.timeText).monospacedDigit().foregroundStyle(Theme.secondaryText)
                }
            } header: {
                Text("Deine theoretische Prüfung")
            } footer: {
                if requirement.minutes.count > 1 {
                    Text("Zwei Zeitangaben: See-Teil und Binnen-Teil werden getrennt geprüft.")
                }
            }
            .listRowBackground(Theme.card)
        }
    }

    // MARK: What the app covers

    private var scopeSection: some View {
        Section {
            HStack {
                Label("Fragen zum Lernen", systemImage: "books.vertical.fill")
                Spacer()
                Text("\(model.questions.count) von \(model.allQuestions.count)")
                    .monospacedDigit()
                    .foregroundStyle(Theme.secondaryText)
            }
            ForEach(model.topics, id: \.self) { topic in
                HStack {
                    Text(topic)
                        .foregroundStyle(Theme.secondaryText)
                    Spacer()
                    Text("\(model.questions(inTopic: topic).count)")
                        .monospacedDigit()
                        .foregroundStyle(Theme.secondaryText)
                }
                .font(.subheadline)
            }
        } header: {
            Text("In der App")
        } footer: {
            Text(scopeNotes.joined(separator: "\n\n"))
        }
        .listRowBackground(Theme.card)
    }

    // MARK: Support

    private var supportSection: some View {
        Section {
            NavigationLink(value: HomeRoute.support) {
                Label("App unterstützen", systemImage: "heart.fill")
            }
        } footer: {
            Text(SupportNote.short)
        }
        .listRowBackground(Theme.card)
    }

    // MARK: Source of the questions

    private var sourceSection: some View {
        Section {
            Text("Fragen und Antworten stammen aus den amtlichen Fragen- und Antwortenkatalogen für den Sportbootführerschein Binnen und See (\(CatalogueSource.edition)) der Wasserstraßen- und Schifffahrtsverwaltung des Bundes.")
                .font(.subheadline)
            SourceLink(title: "Fragenkatalog Binnen", url: CatalogueSource.binnenCatalogue)
            SourceLink(title: "Fragenkatalog See", url: CatalogueSource.seeCatalogue)
            SourceLink(title: "Sportbootführerscheine", url: CatalogueSource.licences)
        } header: {
            Text("Quelle: \(CatalogueSource.name)")
        } footer: {
            Text("Der Wortlaut ist unverändert. Angepasst ist nur die Darstellung: Schallsignale stehen als • (kurz) und — (lang) im Text, die Antworten erscheinen in zufälliger Reihenfolge, und die Abbildungen sind eigene Zeichnungen nach den Vorlagen der Kataloge.")
        }
        .listRowBackground(Theme.card)
    }

    private var scopeNotes: [String] {
        var notes: [String] = []
        let missing = model.missingSections
        if !missing.isEmpty {
            let names = missing.map(\.title).joined(separator: " und ")
            notes.append("\(names) (Kartenarbeit auf der Übungskarte D49) sind nicht Teil der App; die App enthält die Multiple-Choice-Fragen der Kataloge Binnen und See.")
        }
        if case .exam(let requirement) = model.examOutcome, requirement.withoutMotor != nil {
            let count = model.allQuestions.filter(\.isMotorQuestion).count
            notes.append("Für Binnen S werden keine Motorfragen geprüft. Der amtliche Katalog kennzeichnet sie nicht; die App lässt deshalb nach eigener Einordnung \(count) Fragen zu Motor und Propeller, Tanken, Wasserski und Wassermotorrad sowie zur Fahrerlaubnis für Motorboote weg.")
        }
        if model.examOutcome == .conversionOnly {
            notes.append("Du kannst trotzdem mit allen Fragen üben.")
        }
        notes.append("Dein Lernfortschritt bleibt für alle Fragen gespeichert, auch wenn du die Auswahl änderst.")
        return notes
    }
}

/// A row that opens a page on ELWIS in the browser.
private struct SourceLink: View {
    let title: String
    let url: URL

    var body: some View {
        Link(destination: url) {
            HStack {
                Label {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(title)
                            .foregroundStyle(Theme.primaryText)
                        Text("auf ELWIS")
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                    }
                } icon: {
                    Image(systemName: "doc.text.fill")
                        .foregroundStyle(Theme.accent)
                }
                Spacer()
                Image(systemName: "arrow.up.right.square")
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .accessibilityHint("Öffnet die Seite im Browser")
    }
}

private struct OptionLabel: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
    }
}

private struct ExamRow: View {
    let title: String
    let value: String
    let note: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let note {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            Spacer(minLength: 8)
            Text(value)
                .font(.body.weight(.semibold).monospacedDigit())
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(AppModel.preview())
    .environment(SupportStore())
    .environment(FundingTracker())
}
