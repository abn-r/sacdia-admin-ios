import Foundation

struct APIEnvelope<Value: Decodable & Sendable>: Decodable, Sendable {
    let status: String
    let data: Value
    let meta: PageMetadata?
}
