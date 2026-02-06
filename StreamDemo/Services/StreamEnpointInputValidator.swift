import Foundation

protocol StreamEnpointInputValidator {
    func validate(endpoint: StreamEndpoint) throws(StreamEnpointInputValidatorError)
}

enum StreamEnpointInputValidatorError: Error {
    case urlValidation
    case keyValidation
    case allDataValidation
    
    var message: String {
        switch self {
        case .urlValidation:
            "Please check the RTMP URL."
        case .keyValidation:
            "Please check the stream key."
        case .allDataValidation:
            "Please check the RTMP URL and stream key."
        }
    }
}

struct DefaultStreamEnpointInputValidator: StreamEnpointInputValidator {
    func validate(endpoint: StreamEndpoint) throws(StreamEnpointInputValidatorError) {
        let isUrlValid = isValid(url: endpoint.rtmpUrl)
        let isKeyValid = isValid(key: endpoint.streamKey)
        
        switch (isUrlValid, isKeyValid) {
        case (false, false):
            throw .allDataValidation
        case (false, true):
            throw .urlValidation
        case (true, false):
            throw .keyValidation
        case (true, true):
            break
        }
    }
    
    private func isValid(url: String) -> Bool {
        guard !url.isEmpty,
              let url = URL(string: url),
              url.host() != nil,
              url.scheme == "rtmp" else {
            return false
        }
        return true
    }
    
    private func isValid(key: String) -> Bool {
        !key.isEmpty
    }
}

// MARK: - DependencyInjection

private struct StreamEnpointInputValidatorKey: InjectionKey {
    static var currentValue: StreamEnpointInputValidator = DefaultStreamEnpointInputValidator()
}

extension InjectedValues {
    var streamEnpointInputValidator: StreamEnpointInputValidator {
        get { Self[StreamEnpointInputValidatorKey.self] }
        set { Self[StreamEnpointInputValidatorKey.self] = newValue }
    }
}
