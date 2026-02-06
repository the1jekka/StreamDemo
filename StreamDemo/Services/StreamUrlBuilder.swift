import Foundation

protocol StreamUrlBuilder {
    func build(using endpoint: StreamEndpoint) throws(StreamUrlBuilderError) -> URL
}

enum StreamUrlBuilderError: Error {
    case invalidRtmpUrl
    
    var message: String {
        switch self {
        case .invalidRtmpUrl:
            "Please check the RTMP URL."
        }
    }
}

struct DefaultStreamUrlBuilder: StreamUrlBuilder {
    func build(using endpoint: StreamEndpoint) throws(StreamUrlBuilderError) -> URL {
        guard let url = URL(string: endpoint.rtmpUrl) else { throw .invalidRtmpUrl }
        return url.appending(component: endpoint.streamKey)
    }
}

// MARK: - DependencyInjection

private struct StreamUrlBuilderKey: InjectionKey {
    static var currentValue: StreamUrlBuilder = DefaultStreamUrlBuilder()
}

extension InjectedValues {
    var streamUrlBuilder: StreamUrlBuilder {
        get { Self[StreamUrlBuilderKey.self] }
        set { Self[StreamUrlBuilderKey.self] = newValue }
    }
}
