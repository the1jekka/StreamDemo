import Foundation
import AVFoundation

protocol CameraPermissionService {
    func requestPermissionIfNeeded() async -> Bool
}

struct DefaultCameraPermissionService: CameraPermissionService {
    func requestPermissionIfNeeded() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .video)
        default:
            return false
        }
    }
}

// MARK: - DependencyInjection

private struct CameraPermissionServiceKey: InjectionKey {
    static var currentValue: CameraPermissionService = DefaultCameraPermissionService()
}

extension InjectedValues {
    var cameraPermissionService: CameraPermissionService {
        get { Self[CameraPermissionServiceKey.self] }
        set { Self[CameraPermissionServiceKey.self] = newValue }
    }
}
