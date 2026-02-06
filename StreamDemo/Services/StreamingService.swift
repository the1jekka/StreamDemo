import UIKit
import RTMPHaishinKit
import AVFoundation
import HaishinKit
import Synchronization

protocol StreamingService: AnyObject {
    var isMicrophoneAvailable: Bool { get }
    var previewSource: MTHKViewRepresentable.PreviewSource { get }
    
    func start(disconnectionHandler: @Sendable @escaping () -> Void) async throws(StreamingServiceError)
    func stop() async
    func configure(
        cameraPosition: AVCaptureDevice.Position,
        isMicrophoneMuted: Bool
    ) async throws(StreamingServiceError)
    func setMicrophoneMuted(_ isMuted: Bool) async
    func set(cameraPosition: AVCaptureDevice.Position) async throws(StreamingServiceError)
    func register<Effect>(videoEffect: Effect) async -> Bool where Effect: VideoEffect & Sendable
    func unregister<Effect>(videoEffect: Effect) async -> Bool where Effect: VideoEffect & Sendable
    func update(orientation: UIDeviceOrientation)
    func tearDown() async
    func getStreamInfo() -> StreamParameters
}

enum StreamingServiceError: Error, Equatable {
    case audioSession
    case unsupportedCodec
    case cameraPermission
    case microphonePermission
    case cameraNotAvailable(AVCaptureDevice.Position)
    case streamStart
    case session
}

final class HaishinKitStreamingService: StreamingService {
    @Injected(\.cameraPermissionService) private var cameraPermissionService: CameraPermissionService
    @Injected(\.microphonePermissionService) private var microphonePermissionService: MicrophonePermissionService
    private let url: URL
    private let parameters: StreamParameters
    
    private let _session = Mutex<Session?>(nil)
    private let mixer: MediaMixer = MediaMixer(captureSessionMode: .single, multiTrackAudioMixingEnabled: false)
    private let _view = Mutex<MediaMixerOutput?>(nil)
    private let _isMixerConfigurationFinished = Mutex(false)
    private let _isMicrophoneAvailable = Mutex(true)
    
    private var session: Session? {
        get { _session.withLock { $0 } }
        set { _session.withLock { $0 = newValue } }
    }
    
    private var view: MediaMixerOutput? {
        get { _view.withLock { $0 } }
        set { _view.withLock { $0 = newValue } }
    }
    
    private var isMixerConfigurationFinished: Bool {
        get { _isMixerConfigurationFinished.withLock { $0 } }
        set { _isMixerConfigurationFinished.withLock { $0 = newValue } }
    }
    
    init(url: URL, parameters: StreamParameters) {
        self.url = url
        self.parameters = parameters
    }
    
    var isMicrophoneAvailable: Bool {
        get { _isMicrophoneAvailable.withLock { $0 } }
        set { _isMicrophoneAvailable.withLock { $0 = newValue } }
    }
    
    var previewSource: any MTHKViewRepresentable.PreviewSource {
        self
    }
    
    func configure(
        cameraPosition: AVCaptureDevice.Position,
        isMicrophoneMuted: Bool
    ) async throws(StreamingServiceError) {
        if await !cameraPermissionService.requestPermissionIfNeeded() {
            throw .cameraPermission
        }
        
        if await !microphonePermissionService.requestPermissionIfNeeded() {
            throw .microphonePermission
        }
        
        try setupAudioSession()
        try await setupMixer(cameraPosition: cameraPosition, isMicrophoneMuted: isMicrophoneMuted)
        isMixerConfigurationFinished = true
    }
    
    func setMicrophoneMuted(_ isMuted: Bool) async {
        var settings = await mixer.audioMixerSettings
        var track = settings.tracks[0] ?? .init()
        track.isMuted = isMuted
        settings.tracks[0] = track
        await mixer.setAudioMixerSettings(settings)
    }
    
    func set(cameraPosition: AVCaptureDevice.Position) async throws(StreamingServiceError) {
        try await attachCamera(position: cameraPosition)
    }
    
    func start(disconnectionHandler: @Sendable @escaping () -> Void) async throws(StreamingServiceError) {
        guard session == nil else { return }
        
        do {
            let session = try await buildSession()
            self.session = session
            await mixer.addOutput(session.stream)
            try await session.connect(disconnectionHandler)
            
        } catch {
            throw .streamStart
        }
    }
    
    func stop() async {
        guard let session else { return }
        await mixer.removeOutput(session.stream)
        try? await session.close()
        self.session = nil
    }
    
    func register<Effect>(videoEffect: Effect) async -> Bool where Effect: VideoEffect & Sendable {
        await mixer.screen.registerVideoEffect(videoEffect)
    }
    
    func unregister<Effect>(videoEffect: Effect) async -> Bool where Effect: VideoEffect & Sendable {
        await mixer.screen.unregisterVideoEffect(videoEffect)
    }
    
    func update(orientation: UIDeviceOrientation) {
        Task { @ScreenActor in
            await mixer.setVideoOrientation(orientation.captureDeviceVideoOrientation)
            await mixer.screen.size = parameters.video.targetSize(orientation: orientation)
            await updateVideoEncoderSize(orientation: orientation)
        }
    }
    
    func tearDown() async {
        await stop()
        await mixer.stopRunning()
        
        if let view {
            await mixer.removeOutput(view)
        }
        
        view = nil
    }
    
    func getStreamInfo() -> StreamParameters {
       parameters
    }
}

// MARK: - AudioSession

private extension HaishinKitStreamingService {
    func setupAudioSession() throws(StreamingServiceError) {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setPreferredSampleRate(44100)
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP])
            try session.setMode(.default)
            try session.setActive(true)
        } catch {
            throw .audioSession
        }
    }
}

// MARK: - Session

private extension HaishinKitStreamingService {
    func buildSession() async throws(StreamingServiceError) -> Session {
        do {
            await SessionBuilderFactory.shared.register(RTMPSessionFactory())
            guard let session = try await SessionBuilderFactory.shared.make(url)
                .setMode(.publish)
                .build() else {
                throw StreamingServiceError.session
            }
            let orientation = UIDevice.current.orientation
            let videoSettings = parameters.video.buildVideoCodecSettings(orientation: orientation)
            try await session.stream.setVideoSettings(videoSettings)
            await updateVideoEncoderSize(orientation: orientation)
            let audioSettings = parameters.audio.buildAudioCodecSettings()
            try await session.stream.setAudioSettings(audioSettings)
            
            return session
        } catch {
            throw .session
        }
    }
    
    @MainActor
    private func updateVideoEncoderSize(orientation: UIDeviceOrientation) async {
        guard let session else { return }
        var videoSettings = await session.stream.videoSettings
        let targetSize = parameters.video.targetSize(orientation: orientation)
        guard videoSettings.videoSize != targetSize else { return }
        videoSettings.videoSize = targetSize
        try? await session.stream.setVideoSettings(videoSettings)
    }
}

// MARK: - SetupMixer

private extension HaishinKitStreamingService {
    func setupMixer(
        cameraPosition: AVCaptureDevice.Position,
        isMicrophoneMuted: Bool
    ) async throws(StreamingServiceError) {
        await attachMicrophone()
        
        var settings = await mixer.videoMixerSettings
        settings.mode = .offscreen
        await mixer.setVideoMixerSettings(settings)
        try await set(cameraPosition: cameraPosition)
        await mixer.setSessionPreset(.hd1920x1080)
        try? await mixer.setFrameRate(parameters.video.fps)
        
        if let view {
            await mixer.addOutput(view)
        }
        
        await mixer.startRunning()
    }
    
    func attachCamera(position: AVCaptureDevice.Position) async throws(StreamingServiceError) {
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position) else {
            throw .cameraNotAvailable(position)
        }
        do {
            try await mixer.attachVideo(camera) {
                $0.isVideoMirrored = position == .front
            }
        } catch {
            throw .cameraNotAvailable(position)
        }
    }
    
    func attachMicrophone() async {
        guard let device = AVCaptureDevice.default(for: .audio) else {
            isMicrophoneAvailable = false
            return
        }
        
        do {
            try await mixer.attachAudio(device)
        } catch {
            isMicrophoneAvailable = false
        }
    }
}

// MARK: - AudioSettings

private extension StreamParameters.Audio {
    func buildAudioCodecSettings() -> AudioCodecSettings {
        var settings = AudioCodecSettings()
        settings.format = codec.audioCodecSettingsFormat
        settings.bitRate = bitrate
        
        return settings
    }
}

private extension StreamParameters.AudioCodec {
    var audioCodecSettingsFormat: AudioCodecSettings.Format {
        switch self {
        case .aac:
            return .aac
        }
    }
}

// MARK: - VideoSettings

private extension StreamParameters.Video {
    func buildVideoCodecSettings(orientation: UIDeviceOrientation) -> VideoCodecSettings {
        var settings = VideoCodecSettings()
        settings.videoSize = targetSize(orientation: orientation)
        settings.profileLevel = profileLevel
        settings.bitRate = bitrate
        settings.bitRateMode = .average
        settings.maxKeyFrameIntervalDuration = 2
        settings.scalingMode = .trim
        settings.allowFrameReordering = nil
        settings.isHardwareAcceleratedEnabled = true
        settings.isLowLatencyRateControlEnabled = true
        
        return settings
    }
    
    func targetSize(orientation: UIDeviceOrientation) -> CGSize {
        orientation.isLandscape ? CGSize(width: size.height, height: size.width) : size
    }
}

extension HaishinKitStreamingService: MTHKViewRepresentable.PreviewSource {
    func connect(to view: HaishinKit.MTHKView) {
        Task { @MainActor in
            self.view = view
            guard isMixerConfigurationFinished else { return }
            await mixer.addOutput(view)
        }
    }
}

// MARK: - StreamingSeviceFactory

protocol StreamingServiceFactory {
    func build(url: URL, parameters: StreamParameters) -> StreamingService
}

struct DefaultStreamingServiceFactory: StreamingServiceFactory {
    func build(url: URL, parameters: StreamParameters) -> any StreamingService {
        HaishinKitStreamingService(url: url, parameters: parameters)
    }
}

private extension UIDeviceOrientation {
    var captureDeviceVideoOrientation: AVCaptureVideoOrientation {
        switch self {
        case .portrait, .faceUp, .unknown:
            return .portrait
        case .portraitUpsideDown, .faceDown:
            return .portraitUpsideDown
        case .landscapeLeft:
            return .landscapeRight
        case .landscapeRight:
            return .landscapeLeft
        @unknown default:
            return .portrait
        }
    }
}

// MARK: - DependencyInjection

private struct StreamingServiceFactoryKey: InjectionKey {
    static var currentValue: StreamingServiceFactory = DefaultStreamingServiceFactory()
}

extension InjectedValues {
    var streamingServiceFactory: StreamingServiceFactory {
        get { Self[StreamingServiceFactoryKey.self] }
        set { Self[StreamingServiceFactoryKey.self] = newValue }
    }
}
