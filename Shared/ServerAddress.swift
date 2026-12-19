import Foundation

// Each target uses its own defaults domain. Only the HTTPS origin belongs here.
struct ServerAddress {
    private let defaults: UserDefaults
    private let key = "nod.server.origin"
    init(_ defaults: UserDefaults = .standard) { self.defaults = defaults }

    static func url(_ address: String) -> URL? {
        guard let parts = URLComponents(string: address),
              parts.scheme?.lowercased() == "https", parts.host?.isEmpty == false,
              parts.user == nil, parts.password == nil, parts.query == nil,
              parts.fragment == nil, ["", "/"].contains(parts.path),
              !address.contains(where: { $0.isWhitespace }),
              parts.port.map({ (1...65535).contains($0) }) ?? true
        else { return nil }
        return parts.url
    }

    var saved: String {
        guard let origin = defaults.string(forKey: key), Self.url(origin) != nil else { return "" }
        return origin
    }

    func update(_ value: String) {
        let address = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if address.isEmpty { defaults.removeObject(forKey: key) }
        else if Self.url(address) != nil { defaults.set(address, forKey: key) }
    }
}
