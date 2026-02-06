import UIKit
import HaishinKit
import AVFoundation

protocol StreamViewModel: AnyObject, Observable {
    var state: StreamState { get }
    var isStatusButtonEnabled: Bool { get }
    var isPlayButtonEnabled: Bool { get }
    var isMicrophoneMuted: Bool { get }
    var isMicrophoneButtonAvailable: Bool { get }
    var isControlBarVisible: Bool { get }
    var displayedError: StreamingServiceError? { get }
    var previewSource: MTHKViewRepresentable.PreviewSource { get }
    var duration: TimeInterval { get }
    func configure() async
    func update(orientation: UIDeviceOrientation)
    func onViewDisappear()
    func togglePlay()
    func toggleMic()
    func toggleCamera()
    func getStreamParameters() -> StreamParameters
    func handleBackgroundState()
    func handleActiveState()
    func retryAction() -> (() -> Void)?
}

@Observable
final class DefaultStreamViewModel: StreamViewModel {
    private let streamingService: StreamingService
    @ObservationIgnored private var isConfigured = false
    private var durationTask: Task<Void, Never>?
    private var cameraPosition = AVCaptureDevice.Position.back
    var isMicrophoneMuted = false
    var isMicrophoneButtonAvailable = false
    var isControlBarVisible = false
    var displayedError: StreamingServiceError?
    var duration: TimeInterval = 0
    @ObservationIgnored private var shouldRestartStreaming = false
    
    var state = StreamState.offline
    
    init(streamingService: StreamingService) {
        self.streamingService = streamingService
    }
    
    var previewSource: MTHKViewRepresentable.PreviewSource {
        streamingService.previewSource
    }
    
    var isStatusButtonEnabled: Bool {
        state == .online
    }
    
    var isPlayButtonEnabled: Bool {
        switch state {
        case .connecting, .closing:
            return false
        case .online, .offline:
            return true
        }
    }
    
    func configure() async {
        guard !isConfigured else { return }
        isConfigured = true
        
        do {
            try await streamingService.configure(
                cameraPosition: cameraPosition,
                isMicrophoneMuted: isMicrophoneMuted
            )
            isMicrophoneMuted = !streamingService.isMicrophoneAvailable
            isMicrophoneButtonAvailable = streamingService.isMicrophoneAvailable
            isControlBarVisible = true
        } catch {
            await set(error: error)
        }
    }
    
    private func startStreaming() async {
        do {
            state = .connecting
            try await streamingService.start { [weak self] in
                Task { @MainActor in
                    guard let self else { return }
                    await self.stopStreaming()
                }
            }
            UIApplication.shared.isIdleTimerDisabled = true
            durationTask = Task {
                while !Task.isCancelled {
                    do {
                        try await Task.sleep(for: .seconds(1))
                        duration += 1
                    } catch {
                        duration = 0
                    }
                }
            }
            state = .online
        } catch {
            await set(error: error)
        }
    }
    
    private func stopStreaming() async {
        state = .closing
        await streamingService.stop()
        UIApplication.shared.isIdleTimerDisabled = false
        durationTask?.cancel()
        durationTask = nil
        duration = 0
        state = .offline
    }
    
    @MainActor
    private func updateState(using sessionState: SessionReadyState) {
        switch sessionState {
        case .connecting:
            state = .connecting
        case .open:
            state = .online
        case .closing:
            state = .closing
        case .closed:
            state = .offline
        }
    }
    
    func update(orientation: UIDeviceOrientation) {
        streamingService.update(orientation: orientation)
    }
    
    func onViewDisappear() {
        Task {
            await streamingService.tearDown()
            UIApplication.shared.isIdleTimerDisabled = false
            durationTask?.cancel()
            durationTask = nil
        }
    }
    
    func toggleMic() {
        Task {
            isMicrophoneMuted.toggle()
            await streamingService.setMicrophoneMuted(isMicrophoneMuted)
        }
    }
    
    func togglePlay() {
        Task {
            switch state {
            case .connecting, .closing:
                break
            case .offline:
                await startStreaming()
            case .online:
                await stopStreaming()
            }
        }
    }
    
    func toggleCamera() {
        Task {
            switch cameraPosition {
            case .unspecified:
                return
            case .back:
                cameraPosition = .front
            case .front:
                cameraPosition = .back
            @unknown default:
                return
            }
            
            do throws(StreamingServiceError) {
                try await streamingService.set(cameraPosition: cameraPosition)
            } catch {
                await set(error: error)
            }
        }
    }
    
    private func set(error: StreamingServiceError) async {
        displayedError = error
        await streamingService.tearDown()
        isConfigured = false
    }
    
    func getStreamParameters() -> StreamParameters {
        streamingService.getStreamInfo()
    }
    
    func retryAction() -> (() -> Void)? {
        guard let displayedError else { return nil }
        
        switch displayedError {
        case .audioSession, .streamStart, .session:
            return restart
        case .unsupportedCodec:
            return nil
        case .cameraPermission, .microphonePermission:
            return {
                guard let settings = URL(string: UIApplication.openSettingsURLString) else { return }
                UIApplication.shared.open(settings, options: [:], completionHandler: nil)
            }
        case .cameraNotAvailable(let position):
            return {
                self.cameraPosition = position == .back ? .front : .back
                self.restart()
            }
        }
    }
    
    private func restart() {
        Task {
            self.displayedError = nil
            await self.configure()
        }
    }
    
    func handleBackgroundState() {
        Task {
            if state == .online {
                await stopStreaming()
                shouldRestartStreaming = true
            } else {
                shouldRestartStreaming = false
            }
        }
    }
    
    func handleActiveState() {
        Task {
            if let displayedError, displayedError == .cameraPermission || displayedError == .microphonePermission {
                self.displayedError = nil
                await self.configure()
            } else if shouldRestartStreaming {
                await startStreaming()
                shouldRestartStreaming = false
            }
        }
    }
}
