import Foundation

protocol StreamConfigViewModel: AnyObject, Observable {
    var rtmpUrl: String { get set }
    var streamKey: String { get set }
    var errorMessage: String? { get }
    func prepareData() async
    func buildUrl() -> URL?
}

@Observable
final class DefaultStreamConfigViewModel: StreamConfigViewModel {
    @ObservationIgnored @Injected(\.streamUrlBuilder) private var urlBuilder: StreamUrlBuilder
    @ObservationIgnored @Injected(\.streamEndpointHistoryProvider) private var historyProvider: StreamEndpointHistoryProvider
    @ObservationIgnored @Injected(\.streamEnpointInputValidator) private var inputValidator: StreamEnpointInputValidator
    
    var rtmpUrl: String = ""
    var streamKey = ""
    var errorMessage: String?
    
    func prepareData() async {
        guard let endpoint = try? historyProvider.loadHistory() else { return }
        set(endpoint: endpoint)
    }
    
    @MainActor
    private func set(endpoint: StreamEndpoint) {
        rtmpUrl = endpoint.rtmpUrl
        streamKey = endpoint.streamKey
    }
    
    func buildUrl() -> URL? {
        let endpoint = StreamEndpoint(
            rtmpUrl: rtmpUrl.trimmingCharacters(in: .whitespacesAndNewlines),
            streamKey: streamKey.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        
        do {
            try inputValidator.validate(endpoint: endpoint)
        } catch {
            errorMessage = error.message
            return nil
        }
        
        do {
            let url = try urlBuilder.build(using: endpoint)
            try? historyProvider.persist(endpoint: endpoint)
            
            return url
        } catch {
            errorMessage = error.message
            return nil
        }
    }
}
