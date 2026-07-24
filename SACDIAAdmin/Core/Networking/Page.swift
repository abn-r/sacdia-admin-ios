import Foundation

struct PageMetadata: Codable, Equatable, Sendable {
    let page: Int
    let limit: Int
    let total: Int
    let totalPages: Int
    let hasNextPage: Bool
    let hasPreviousPage: Bool
}

enum PageDecodingError: Error, Equatable, Sendable {
    case missingMetadata
}

struct Page<Item: Sendable>: Sendable {
    let items: [Item]
    let metadata: PageMetadata

    init(items: [Item], metadata: PageMetadata) {
        self.items = items
        self.metadata = metadata
    }
}

extension Page where Item: Decodable {
    init(envelope: APIEnvelope<[Item]>) throws {
        guard let metadata = envelope.meta else {
            throw PageDecodingError.missingMetadata
        }
        self.init(items: envelope.data, metadata: metadata)
    }
}
