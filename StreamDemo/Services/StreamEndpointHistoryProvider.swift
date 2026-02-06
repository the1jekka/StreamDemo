import Foundation

protocol StreamEndpointHistoryProvider {
    func persist(endpoint: StreamEndpoint) throws
    func loadHistory() throws -> StreamEndpoint?
}

struct UserDefaultsStreamEndpointHistoryProvider: StreamEndpointHistoryProvider {
    private let userDefaults: UserDefaults
    
    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }
    
    func persist(endpoint: StreamEndpoint) throws {
        let encoder = JSONEncoder()
        let data = try encoder.encode(endpoint)
        userDefaults.set(data, forKey: key)
    }
    
    func loadHistory() throws -> StreamEndpoint? {
        guard let data = userDefaults.data(forKey: key) else { return nil }
        let decoder = JSONDecoder()
        let endpoint = try decoder.decode(StreamEndpoint.self, from: data)
        
        return endpoint
    }
    
    private var key: String {
        "com.eugene.korotky.stream.test.endpoint.history"
    }
}

// MARK: - DependencyInjection

private struct StreamEndpointHistoryProviderKey: InjectionKey {
    static var currentValue: StreamEndpointHistoryProvider = UserDefaultsStreamEndpointHistoryProvider()
}

extension InjectedValues {
    var streamEndpointHistoryProvider: StreamEndpointHistoryProvider {
        get { Self[StreamEndpointHistoryProviderKey.self] }
        set { Self[StreamEndpointHistoryProviderKey.self] = newValue }
    }
}
