import Foundation

/// Loads the question catalogue from a JSON file.
///
/// The file format is `{ "questions": [ ... ] }`. Invalid entries (missing required fields,
/// fewer than two answers, `correctAnswer` out of range, duplicate IDs) are skipped instead
/// of breaking the whole catalogue, and their count is reported in `LoadResult.skippedCount`.
struct QuestionRepository {
    static let defaultResourceName = "questions"

    struct LoadResult {
        let questions: [Question]
        let skippedCount: Int
    }

    enum LoadError: LocalizedError, Equatable {
        case fileNotFound(String)
        case unreadable(String)
        case noValidQuestions

        var errorDescription: String? {
            switch self {
            case .fileNotFound(let name):
                return "The question database \"\(name)\" was not found in the app bundle."
            case .unreadable(let reason):
                return "The question database could not be read: \(reason)"
            case .noValidQuestions:
                return "The question database does not contain any valid questions."
            }
        }
    }

    /// Loads `questions.json` (or another JSON resource) from the given bundle.
    func loadBundled(bundle: Bundle = .main, resource: String = QuestionRepository.defaultResourceName) throws -> LoadResult {
        guard let url = bundle.url(forResource: resource, withExtension: "json") else {
            throw LoadError.fileNotFound("\(resource).json")
        }
        return try load(from: url)
    }

    func load(from url: URL) throws -> LoadResult {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw LoadError.unreadable(error.localizedDescription)
        }
        return try decode(data)
    }

    func decode(_ data: Data) throws -> LoadResult {
        let raw: RawDatabase
        do {
            raw = try JSONDecoder().decode(RawDatabase.self, from: data)
        } catch {
            throw LoadError.unreadable(String(describing: error))
        }

        var seenIDs = Set<String>()
        var questions: [Question] = []
        var skipped = 0

        for (offset, entry) in raw.questions.enumerated() {
            guard let question = entry.value, question.isValid, !seenIDs.contains(question.id) else {
                skipped += 1
                continue
            }
            seenIDs.insert(question.id)
            // Questions without a number get their position in the file.
            questions.append(question.number > 0 ? question : question.withNumber(offset + 1))
        }

        guard !questions.isEmpty else { throw LoadError.noValidQuestions }
        return LoadResult(questions: questions, skippedCount: skipped)
    }

    /// Topics in order of first appearance in the database.
    static func topics(in questions: [Question]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for question in questions where !seen.contains(question.topic) {
            seen.insert(question.topic)
            result.append(question.topic)
        }
        return result
    }
}

// MARK: - Lenient decoding

private struct RawDatabase: Decodable {
    let questions: [LossyQuestion]
}

/// Decodes a question, or `nil` if that single entry is malformed.
private struct LossyQuestion: Decodable {
    let value: Question?

    init(from decoder: Decoder) throws {
        value = try? Question(from: decoder)
    }
}
