import SwiftUI

@Observable
final class StreamCoordinator: @MainActor Coordinator {
    typealias Route = StreamRoute
    
    @ObservationIgnored @Injected(\.streamingServiceFactory) private var streamingServiceFactory: StreamingServiceFactory
    let navigationController = NavigationController<StreamRoute>()
    
    var rootView: some View {
        StreamConfigView(viewModel: DefaultStreamConfigViewModel())
            .environment(self)
    }
    
    func coordinate(_ route: Route) -> some View {
        switch route {
        case .stream(let url):
            StreamView(
                viewModel: DefaultStreamViewModel(
                    streamingService: streamingServiceFactory.build(
                        url: url,
                        parameters: .default
                    )
                )
            )
            .environment(self)
        case .streamInfo(let info):
            StreamInfo(info: info)
        }
    }
}
