import Foundation

enum NetworkAvailability: Sendable, Equatable {
    case online
    case offline
}

enum LoadState<Value: Sendable>: Sendable {
    case idle
    case loading(previous: Value?)
    case loaded(Value)
    case empty
    case failed(APIError, previous: Value?)
}

enum MutationState: Sendable, Equatable {
    case idle
    case validating
    case saving
    case succeeded
    case failed(APIError)
}

struct ListQuery: Sendable, Equatable {
    var text: String = ""

    func matches(_ values: [String]) -> Bool {
        let needle = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return true }
        let normalizedNeedle = needle.folding(
            options: [.caseInsensitive, .diacriticInsensitive],
            locale: .current
        )
        return values.contains {
            $0.folding(
                options: [.caseInsensitive, .diacriticInsensitive],
                locale: .current
            ).contains(normalizedNeedle)
        }
    }
}

struct FormIssue: Identifiable, Sendable, Equatable {
    let field: String?
    let message: String

    var id: String { "\(field ?? "global"):\(message)" }

    init(field: String?, message: String) {
        self.field = field
        self.message = message
    }

    init(_ violation: FieldViolation) {
        self.init(field: violation.field, message: violation.message)
    }
}
