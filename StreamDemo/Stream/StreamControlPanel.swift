import SwiftUI

struct StreamControlPanel<ViewModel: StreamViewModel>: View {
    @Bindable var viewModel: ViewModel
    @Environment(StreamCoordinator.self) private var coordinator
    
    var body: some View {
        VStack(spacing: DesignSystem.Spacing.medium) {
            status
            Spacer()
            controlButtons
        }
        .padding(.all, DesignSystem.Spacing.large)
    }
    
    private var status: some View {
        HStack(spacing: DesignSystem.Spacing.medium) {
            statusButton
            Spacer()
            durationLabel
        }
    }
    
    private var controlButtons: some View {
        HStack(spacing: DesignSystem.Spacing.medium) {
            playButton
            Spacer()
            cameraButton
            
            if viewModel.isMicrophoneButtonAvailable {
                micButton
            }
        }
        .padding(.all, DesignSystem.Spacing.large)
        .glassEffect(.regular, in: .capsule(style: .continuous))
    }
    
    private var statusButton: some View {
        Button {
            let parameters = viewModel.getStreamParameters()
            coordinator.navigationController.present(route: .streamInfo(parameters))
        } label: {
            Text(viewModel.state.title)
                .foregroundStyle(viewModel.state.titleColor)
                .font(DesignSystem.Typography.bodyFont)
                .padding(.horizontal, DesignSystem.Spacing.medium)
                .padding(.vertical, DesignSystem.Spacing.small)
                .background(Capsule(style: .continuous).fill(viewModel.state.backgroundColor))
        }
        .glassEffect(.regular.interactive(), in: .capsule(style: .continuous))
        .disabled(!viewModel.isStatusButtonEnabled)
    }
    
    @ViewBuilder
    private var durationLabel: some View {
        Text(Duration.seconds(viewModel.duration).formatted(.time(pattern: .hourMinuteSecond)))
            .padding(.all, DesignSystem.Spacing.medium)
            .background(Capsule().glassEffect())
    }
    
    private var playButton: some View {
        controlButton(
            image: playButtonImageName,
            enabled: viewModel.isPlayButtonEnabled,
            action: viewModel.togglePlay
        )
    }
    
    private var playButtonImageName: String {
        switch viewModel.state {
        case .closing, .online:
            return "stop.fill"
        case .connecting, .offline:
            return "play.fill"
        }
    }
    
    private var micButton: some View {
        controlButton(
            image: micButtonImageName,
            enabled: true,
            action: viewModel.toggleMic
        )
    }
    
    private var micButtonImageName: String {
        viewModel.isMicrophoneMuted ? "mic.slash.fill" : "mic.fill"
    }
    
    private var cameraButton: some View {
        controlButton(
            image: "camera.rotate",
            enabled: true,
            action: viewModel.toggleCamera
        )
    }
    
    private func controlButton(image: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: image)
                .font(DesignSystem.Typography.bodyFont)
                .symbolRenderingMode(.monochrome)
                .padding(.all, DesignSystem.Spacing.small)
                .contentTransition(.symbolEffect(.replace))
        }
        .disabled(!enabled)
    }
}

//#Preview {
//    StreamControlPanel()
//}
