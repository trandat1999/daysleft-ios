import Foundation

struct CatalogHTTPResult: Sendable {
    var statusCode: Int
    var etag: String?
    var data: Data
}

enum CatalogAPIError: Error {
    case missingBaseURL
    case transport(String)
}

struct CatalogAPI: Sendable {
    var baseURL: URL
    var session: URLSession = .shared

    func get(path: String, query: [String: String], etag: String?) async throws -> CatalogHTTPResult {
        guard var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false) else {
            throw CatalogAPIError.missingBaseURL
        }
        components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }.sorted { $0.name < $1.name }
        guard let url = components.url else { throw CatalogAPIError.missingBaseURL }
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let etag, !etag.isEmpty {
            request.setValue(etag, forHTTPHeaderField: "If-None-Match")
        }
        do {
            let (data, response) = try await session.data(for: request)
            let http = response as? HTTPURLResponse
            return CatalogHTTPResult(
                statusCode: http?.statusCode ?? 0,
                etag: http?.value(forHTTPHeaderField: "ETag"),
                data: data
            )
        } catch {
            throw CatalogAPIError.transport(error.localizedDescription)
        }
    }
}

enum APIEndpoint {
    static var baseURL: URL? {
        let raw = Bundle.main.object(forInfoDictionaryKey: "DAYSLEFT_API_BASE_URL") as? String ?? ""
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains("REPLACE") else { return nil }
        return URL(string: trimmed)
    }

    static func query(since: Date?, country: String?) -> [String: String] {
        var items = [
            "platform": "ios",
            "appVersion": AppVersion.current
        ]
        if let since {
            items["since"] = APIDates.string(from: since)
        }
        if let country, country.count == 2 {
            items["country"] = country.uppercased()
        }
        return items
    }

    static var deviceCountry: String? {
        Locale.current.region?.identifier
    }
}
