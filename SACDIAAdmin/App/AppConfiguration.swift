import Foundation

struct AppConfiguration: Sendable, Equatable {
    let apiBaseURL: URL?

    init(infoDictionary: [String: Any]) {
        guard let rawValue = infoDictionary["SACDIA_API_BASE_URL"] as? String,
              let url = URL(string: rawValue),
              url.scheme?.lowercased() == "https",
              url.host != nil,
              url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/")) == "api/v1" else {
            apiBaseURL = nil
            return
        }
        apiBaseURL = url
    }

    static var main: AppConfiguration { AppConfiguration(infoDictionary: Bundle.main.infoDictionary ?? [:]) }
}
