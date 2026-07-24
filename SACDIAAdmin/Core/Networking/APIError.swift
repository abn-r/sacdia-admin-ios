import Foundation

struct APIError: Error, Equatable, Sendable, LocalizedError {
    enum Kind: String, Equatable, Sendable {
        case authentication
        case badRequest
        case conflict
        case decoding
        case invalidRequest
        case invalidResponse
        case network
        case notFound
        case permission
        case rateLimited
        case server
        case validation
    }

    let kind: Kind
    let statusCode: Int?
    let code: String?
    let message: String
    let fieldViolations: [FieldViolation]

    var errorDescription: String? {
        message
    }

    var isTransient: Bool {
        kind == .network || kind == .server || kind == .rateLimited
    }

    static func invalidRequest(message: String) -> APIError {
        APIError(kind: .invalidRequest, statusCode: nil, code: nil, message: message, fieldViolations: [])
    }

    static func invalidResponse(message: String) -> APIError {
        APIError(kind: .invalidResponse, statusCode: nil, code: nil, message: message, fieldViolations: [])
    }

    static func decoding(_ error: Error) -> APIError {
        APIError(
            kind: .decoding,
            statusCode: nil,
            code: nil,
            message: String(localized: "No fue posible leer la respuesta del servidor."),
            fieldViolations: []
        )
    }

    static func transport(_ error: URLError) -> APIError {
        APIError(
            kind: .network,
            statusCode: nil,
            code: error.code.rawValue.description,
            message: String(localized: "No fue posible establecer una conexión de red."),
            fieldViolations: []
        )
    }

    static func fromResponse(statusCode: Int, data: Data) -> APIError {
        let payload = try? JSONDecoder().decode(JSONValue.self, from: data)
        let object = payload?.objectValue
        let message = normalizedMessage(from: object?["message"])
            ?? HTTPURLResponse.localizedString(forStatusCode: statusCode)

        return APIError(
            kind: kind(for: statusCode),
            statusCode: statusCode,
            code: object?["code"]?.stringValue,
            message: message,
            fieldViolations: payload.map { FieldViolation.normalize(from: $0) } ?? []
        )
    }

    private static func normalizedMessage(from value: JSONValue?) -> String? {
        guard let value else {
            return nil
        }

        let messages = value.stringLeaves
        guard !messages.isEmpty else {
            return nil
        }
        return messages.joined(separator: "\n")
    }

    private static func kind(for statusCode: Int) -> Kind {
        switch statusCode {
        case 400:
            .badRequest
        case 401:
            .authentication
        case 403:
            .permission
        case 404:
            .notFound
        case 409:
            .conflict
        case 422:
            .validation
        case 429:
            .rateLimited
        case 500 ... 599:
            .server
        default:
            .invalidResponse
        }
    }
}

enum JSONValue: Decodable, Sendable, Equatable {
    case array([JSONValue])
    case bool(Bool)
    case null
    case number(Double)
    case object([String: JSONValue])
    case string(String)

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()

        if container.decodeNil() {
            self = .null
        } else if let bool = try? container.decode(Bool.self) {
            self = .bool(bool)
        } else if let number = try? container.decode(Double.self) {
            self = .number(number)
        } else if let string = try? container.decode(String.self) {
            self = .string(string)
        } else if let array = try? container.decode([JSONValue].self) {
            self = .array(array)
        } else {
            self = .object(try container.decode([String: JSONValue].self))
        }
    }

    var objectValue: [String: JSONValue]? {
        guard case let .object(value) = self else {
            return nil
        }
        return value
    }

    var stringValue: String? {
        guard case let .string(value) = self else {
            return nil
        }
        return value
    }

    var isScalarString: Bool {
        if case .string = self {
            return true
        }
        return false
    }

    var stringLeaves: [String] {
        switch self {
        case let .string(value):
            [value]
        case let .array(values):
            values.flatMap(\.stringLeaves)
        case let .object(values):
            values.keys.sorted().flatMap { values[$0]?.stringLeaves ?? [] }
        case .bool, .null, .number:
            []
        }
    }
}
