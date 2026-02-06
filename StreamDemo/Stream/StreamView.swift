import SwiftUI
import HaishinKit
import AVFoundation

struct StreamView<ViewModel: StreamViewModel>: View {
    @State private var viewModel: ViewModel
    @Environment(StreamCoordinator.self) var coordinator
    @Environment(\.scenePhase) private var scenePhase
    
    init(viewModel: ViewModel) {
        _viewModel = State(initialValue: viewModel)
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            MTHKViewRepresentable(previewSource: viewModel.previewSource, videoGravity: .resizeAspectFill)
                .ignoresSafeArea()
            StreamControlPanel(viewModel: viewModel)
                .transition(.opacity)
                .animation(.easeInOut, value: viewModel.isControlBarVisible)
                .opacity(viewModel.isControlBarVisible ? 1 : 0)
        }
        .overlay {
            if let error = viewModel.displayedError {
                StreamErrorView.generic(error: error, retryAction: viewModel.retryAction())
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)) { _ in
            viewModel.update(orientation: UIDevice.current.orientation)
        }
        .onChange(of: scenePhase) {
            guard $1 != $0 else { return }
            
            switch $1 {
            case .background:
                viewModel.handleBackgroundState()
            case .active:
                viewModel.handleActiveState()
            default:
                break
            }
        }
        .task { await viewModel.configure() }
        .onDisappear { viewModel.onViewDisappear() }
    }
}

//#Preview {
//    StreamView()
//}
