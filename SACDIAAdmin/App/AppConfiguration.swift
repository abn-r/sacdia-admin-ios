import Foundation

struct AppConfiguration: Sendable, Equatable {
    let apiBaseURL: URL?

    init(
        infoDictionary: [String: Any],
        allowsLocalDevelopmentHTTP: Bool = Self.allowsLocalDevelopmentHTTP,
        fallbackBaseURL: String? = nil
    ) {
        let configuredBaseURL = infoDictionary["SACDIA_API_BASE_URL"] as? String
        let rawValue = configuredBaseURL?.isEmpty == false ? configuredBaseURL : fallbackBaseURL

        guard let rawValue,
              let url = URL(string: rawValue),
              let scheme = url.scheme?.lowercased(),
              let host = url.host?.lowercased(),
              scheme == "https" || (
                  allowsLocalDevelopmentHTTP
                      && scheme == "http"
                      && Self.loopbackHosts.contains(host)
              ),
              url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/")) == "api/v1" else {
            apiBaseURL = nil
            return
        }
        apiBaseURL = url
    }

    static var main: AppConfiguration {
        AppConfiguration(
            infoDictionary: Bundle.main.infoDictionary ?? [:],
            fallbackBaseURL: developmentBaseURL
        )
    }

    private static let loopbackHosts: Set<String> = ["localhost", "127.0.0.1", "::1"]

    private static var allowsLocalDevelopmentHTTP: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }

    private static var developmentBaseURL: String? {
        #if DEBUG
        ProcessInfo.processInfo.environment["SACDIA_API_BASE_URL"]
            ?? "http://localhost:3000/api/v1"
        #else
        nil
        #endif
    }
}
