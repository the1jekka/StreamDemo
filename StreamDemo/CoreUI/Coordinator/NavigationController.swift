import SwiftUI

@Observable
final class NavigationController<Route: Codable & Hashable & Identifiable> {
    var navigationPath = NavigationPath()
    var presentedRoute: Route?
    
    func push(route: Route) {
        navigationPath.append(route)
    }
    
    func present(route: Route) {
        presentedRoute = route
    }
}
