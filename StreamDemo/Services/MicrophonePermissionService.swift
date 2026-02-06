import Foundation
import AVFoundation

protocol MicrophonePermissionService {
    func requestPermissionIfNeeded() async -> Bool
}

struct DefaultMicrophonePermissionService: MicrophonePermissionService {
    func requestPermissionIfNeeded() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .audio)
        default:
            return false
        }
    }
}

// MARK: - DependencyInjection

private struct MicrophonePermissionServiceKey: InjectionKey {
    static var currentValue: MicrophonePermissionService = DefaultMicrophonePermissionService()
}

extension InjectedValues {
    var microphonePermissionService: MicrophonePermissionService {
        get { Self[MicrophonePermissionServiceKey.self] }
        set { Self[MicrophonePermissionServiceKey.self] = newValue }
    }
}
