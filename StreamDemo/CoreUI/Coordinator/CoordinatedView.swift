import SwiftUI

struct CoordinatedView<C: Coordinator>: View {
    @State private var coordinator: C
    @State private var navigationController: NavigationController<C.Route>
    
    init(coordinator: C) {
        _coordinator = State(initialValue: coordinator)
        _navigationController = State(initialValue: coordinator.navigationController)
    }
    
    var body: some View {
        NavigationStack(path: $navigationController.navigationPath) {
            coordinator.rootView
                .navigationDestination(for: C.Route.self) {
                    coordinator.coordinate($0)
                }
        }
        .sheet(item: $navigationController.presentedRoute) {
            coordinator.coordinate($0)
        }
    }
}

#if DEBUG
@Observable
final class PreviewCoordinator: @MainActor Coordinator {
    let navigationController = NavigationController<PreviewRoute>()
    
    var rootView: some View {
        VStack {
            Button("Preview NavigationStack") { [weak self] in
                guard let self else { return }
                navigationController.push(route: .test)
            }
            
            Button("Preview Modal") { [weak self] in
                guard let self else { return }
                navigationController.present(route: .test)
            }
        }
        .padding()
    }
    
    func coordinate(_ route: PreviewRoute) -> some View {
        switch route {
        case .test:
            Text("Preview Destination")
        }
    }
}

enum PreviewRoute: Codable, Hashable, Identifiable {
    case test
    
    var id: String {
        String(describing: self)
    }
}

#Preview {
    CoordinatedView(coordinator: PreviewCoordinator())
}
#endif
