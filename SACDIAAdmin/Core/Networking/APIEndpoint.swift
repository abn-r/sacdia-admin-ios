import Foundation

enum HTTPMethod: String, Sendable {
    case delete = "DELETE"
    case get = "GET"
    case patch = "PATCH"
    case post = "POST"
    case put = "PUT"
}

struct APIQueryItem: Sendable, Equatable {
    let name: String
    let value: String?

    init(name: String, value: String? = nil) {
        self.name = name
        self.value = value
    }
}

enum APIRequestRetryPolicy: Sendable, Equatable {
    case none
    case transientReadOnce
}

struct APIEndpoint: Sendable {
    let method: HTTPMethod
    let path: String
    let query: [APIQueryItem]
    let headers: [String: String]
    let body: Data?
    let retryPolicy: APIRequestRetryPolicy

    init(
        method: HTTPMethod,
        path: String,
        query: [APIQueryItem] = [],
        headers: [String: String] = [:],
        body: Data? = nil,
        retryPolicy: APIRequestRetryPolicy = .none
    ) {
        self.method = method
        self.path = path
        self.query = query
        self.headers = headers
        self.body = body
        self.retryPolicy = retryPolicy
    }

    func makeRequest(baseURL: URL, accessToken: String? = nil) throws -> URLRequest {
        guard !path.isEmpty else {
            throw APIError.invalidRequest(message: String(localized: "La ruta de la API no puede estar vacía."))
        }

        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)
        if query.isEmpty {
            components?.queryItems = nil
        } else {
            components?.queryItems = query
                .sorted { lhs, rhs in
                    if lhs.name == rhs.name {
                        return (lhs.value ?? "") < (rhs.value ?? "")
                    }
                    return lhs.name < rhs.name
                }
                .map { URLQueryItem(name: $0.name, value: $0.value) }
        }

        guard let url = components?.url else {
            throw APIError.invalidRequest(message: String(localized: "No fue posible construir la URL de la API."))
        }

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if body != nil {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        if let accessToken, !accessToken.isEmpty {
            request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        }

        for (name, value) in headers {
            request.setValue(value, forHTTPHeaderField: name)
        }

        return request
    }
}
