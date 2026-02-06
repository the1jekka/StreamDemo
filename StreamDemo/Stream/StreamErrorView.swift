import SwiftUI
import AVFoundation

struct StreamErrorView<
    Label: View,
    Description: View,
    Actions: View
>: View {
    private let label: Label
    private let description: Description
    private let actions: Actions

    public init(
        @ViewBuilder label: () -> Label,
        @ViewBuilder description: () -> Description,
        @ViewBuilder actions: () -> Actions
    ) {
        self.label = label()
        self.description = description()
        self.actions = actions()
    }
    
    var body: some View {
        ContentUnavailableView {
            label
        } description: {
            description
        } actions: {
            actions
        }
    }
}

// MARK: - Predefined

extension StreamErrorView where
    Label == StreamErrorContent.Label,
    Description == StreamErrorContent.Description,
    Actions == StreamErrorContent.Actions {
    static func generic(
        error: StreamingServiceError,
        retryAction: (() -> Void)? = nil
    ) -> Self {
        StreamErrorView {
            StreamErrorContent.Label(title: error.title)
        } description: {
            StreamErrorContent.Description(text: error.description)
        } actions: {
            StreamErrorContent.Actions(title: error.retryButtonTitle, action: retryAction)
        }
    }
}

private extension StreamingServiceError {
    var title: String {
        switch self {
        case .audioSession:
            "Audio session error"
        case .unsupportedCodec:
            "Unsupported codec"
        case .cameraPermission:
            "Camera permission required"
        case .microphonePermission:
            "Microphone permission required"
        case .cameraNotAvailable:
            "Camera not available"
        case .streamStart:
            "Streaming not ready"
        case .session:
            "Streaming not ready"
        }
    }
    
    var description: String? {
        switch self {
        case .audioSession:
            "Could not activate audio for streaming. Close other audio apps and try again."
        case .unsupportedCodec:
            "Please check stream parameters and try again."
        case .cameraPermission:
            "Please allow access to your camera to stream."
        case .microphonePermission:
            "Please allow access to your microphone to stream."
        case .cameraNotAvailable(let position):
            "This device doesn’t have a \(position == .front ? "front" : "back") camera. Try switching the camera."
        case .streamStart:
            "Please try again."
        case .session:
            "Please try again."
        }
    }
    
    var retryButtonTitle: String? {
        switch self {
        case .audioSession:
            "Retry"
        case .unsupportedCodec:
            nil
        case .cameraPermission:
            "Retry"
        case .microphonePermission:
            "Retry"
        case .cameraNotAvailable:
            "Switch"
        case .streamStart:
            "Retry"
        case .session:
            "Retry"
        }
    }
}

// MARK: - Content

enum StreamErrorContent {
    struct Label: View {
        let title: String
        
        var body: some View {
            Text(title)
                .font(DesignSystem.Typography.titleFont.bold())
        }
    }

    struct Description: View {
        let text: String?
        
        var body: some View {
            if let text {
                Text(text)
                    .font(DesignSystem.Typography.bodyFont)
            } else {
                Spacer()
                    .frame(height: 16)
            }
        }
    }

    struct Actions: View {
        let title: String?
        let action: (() -> Void)?

        var body: some View {
            if let title, let action {
                Button(title, action: action)
                    .buttonStyle(.borderless)
            }
        }
    }
}

#Preview {
    StreamErrorView.generic(error: .cameraPermission)
}
