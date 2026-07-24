import Foundation

struct FieldViolation: Codable, Equatable, Sendable, Identifiable {
    let field: String?
    let message: String

    var id: String {
        "\(field ?? "global"):\(message)"
    }

    static func normalize(from root: JSONValue) -> [FieldViolation] {
        guard case let .object(object) = root else {
            return normalize(root, path: [])
        }

        var violations: [FieldViolation] = []
        if let message = object["message"], !message.isScalarString {
            violations += normalize(message, path: [])
        }

        for key in ["details", "errors", "constraints", "children"] {
            if let value = object[key] {
                violations += normalize(value, path: [], isConstraintMap: key == "constraints")
            }
        }

        var seen = Set<String>()
        return violations.filter { seen.insert($0.id).inserted }
    }

    private static func normalize(
        _ value: JSONValue,
        path: [String],
        isConstraintMap: Bool = false
    ) -> [FieldViolation] {
        switch value {
        case let .string(message):
            return [FieldViolation(field: path.isEmpty ? nil : path.joined(separator: "."), message: message)]
        case let .array(values):
            return values.flatMap { normalize($0, path: path, isConstraintMap: isConstraintMap) }
        case let .object(object):
            let explicitField = object["property"]?.stringValue ?? object["field"]?.stringValue
            let currentPath = explicitField.map { path + [$0] } ?? path
            var violations: [FieldViolation] = []
            let structuredKeys = Set(["message", "details", "errors", "constraints", "children"])

            for key in ["message", "details", "errors", "constraints", "children"] {
                guard let nestedValue = object[key] else {
                    continue
                }
                violations += normalize(
                    nestedValue,
                    path: currentPath,
                    isConstraintMap: key == "constraints"
                )
            }

            for key in object.keys.sorted() where !structuredKeys.contains(key) && !["property", "field", "target", "value", "statusCode", "error", "code", "path", "timestamp", "status"].contains(key) {
                guard let nestedValue = object[key] else {
                    continue
                }
                violations += normalize(
                    nestedValue,
                    path: isConstraintMap ? currentPath : currentPath + [key]
                )
            }
            return violations
        case .null, .bool, .number:
            return []
        }
    }
}
