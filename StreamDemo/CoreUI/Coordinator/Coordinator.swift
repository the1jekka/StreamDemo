import SwiftUI

protocol Coordinator: AnyObject, Observable {
    associatedtype Route: Codable & Hashable & Identifiable
    associatedtype Destination: View
    associatedtype RootView: View

    var navigationController: NavigationController<Route> { get }
    
    @ViewBuilder @MainActor func coordinate(_ route: Route) -> Destination
    @ViewBuilder @MainActor var rootView: RootView { get }
}
