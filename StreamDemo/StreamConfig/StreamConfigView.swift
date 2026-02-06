import SwiftUI

struct StreamConfigView<ViewModel: StreamConfigViewModel>: View {
    @State private var viewModel: ViewModel
    @Environment(StreamCoordinator.self) var coordinator
    
    init(viewModel: ViewModel) {
        _viewModel = State(initialValue: viewModel)
    }
    
    var body: some View {
        VStack(spacing: DesignSystem.Spacing.medium) {
            inputForm
            continueButton
        }
        .task { await viewModel.prepareData() }
        .background(.background.secondary)
        .navigationTitle("Stream Config")
    }
    
    private var inputForm: some View {
        Form {
            Section {
                field(label: "RTMP URL", placeholder: "rtmp://example.com", text: $viewModel.rtmpUrl)
                field(label: "Stream key", placeholder: "", text: $viewModel.streamKey)
            } footer: {
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }
        }
        .safeAreaPadding(.top, DesignSystem.Spacing.medium)
        .scrollBounceBehavior(.basedOnSize)
    }
    
    private var inputFormBackground: some View {
        RoundedRectangle(cornerRadius: DesignSystem.Spacing.medium, style: .continuous)
            .fill(.background.quaternary)
    }
    
    private func field(
        label: String,
        placeholder: String,
        text: Binding<String>
    ) -> some View {
        Field.formInputField(label: label, placeholder: placeholder, text: text)
            .font(DesignSystem.Typography.bodyFont)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .lineLimit(1)
    }
    
    private var continueButton: some View {
        Button("Continue") {
            guard let url = viewModel.buildUrl() else { return }
            coordinator.navigationController.push(route: .stream(url))
        }
        .buttonStyle(.glass)
        .padding(.bottom, DesignSystem.Spacing.medium)
    }
}

#Preview {
    CoordinatedView(coordinator: StreamCoordinator())
}
