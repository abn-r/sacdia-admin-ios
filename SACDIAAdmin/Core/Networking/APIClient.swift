import Foundation

actor APIClient {
    private let baseURL: URL
    private let session: URLSession
    private let decoder: JSONDecoder

    init(baseURL: URL, session: URLSession = .shared, decoder: JSONDecoder = APIClient.makeDecoder()) {
        self.baseURL = baseURL
        self.session = session
        self.decoder = decoder
    }

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)
            let formatter = ISO8601DateFormatter(); formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: value) { return date }
            let fallback = ISO8601DateFormatter(); fallback.formatOptions = [.withInternetDateTime]
            guard let date = fallback.date(from: value) else { throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid ISO-8601 date") }
            return date
        }
        return decoder
    }

    func execute<Response: Decodable & Sendable>(
        _ endpoint: APIEndpoint,
        as responseType: Response.Type
    ) async throws -> Response {
        try await execute(endpoint, accessToken: nil, as: responseType)
    }

    func execute<Response: Decodable & Sendable>(
        _ endpoint: APIEndpoint,
        accessToken: String?,
        as responseType: Response.Type
    ) async throws -> Response {
        let data = try await perform(endpoint, accessToken: accessToken)

        do {
            return try decoder.decode(Response.self, from: data)
        } catch {
            throw APIError.decoding(error)
        }
    }

    func executeVoid(_ endpoint: APIEndpoint) async throws {
        try await executeVoid(endpoint, accessToken: nil)
    }

    func executeVoid(_ endpoint: APIEndpoint, accessToken: String?) async throws {
        _ = try await perform(endpoint, accessToken: accessToken)
    }

    private func perform(_ endpoint: APIEndpoint, accessToken: String?) async throws -> Data {
        do {
            return try await performOnce(endpoint, accessToken: accessToken)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as APIError where endpoint.retryPolicy == .transientReadOnce && endpoint.method == .get && error.isTransient {
            return try await performOnce(endpoint, accessToken: accessToken)
        } catch {
            throw error
        }
    }

    private func performOnce(_ endpoint: APIEndpoint, accessToken: String?) async throws -> Data {
        let request = try endpoint.makeRequest(baseURL: baseURL, accessToken: accessToken)

        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse(message: String(localized: "La respuesta del servidor no fue HTTP."))
            }

            guard (200 ... 299).contains(httpResponse.statusCode) else {
                throw APIError.fromResponse(statusCode: httpResponse.statusCode, data: data)
            }

            return data
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch let error as URLError {
            throw APIError.transport(error)
        }
    }
}
