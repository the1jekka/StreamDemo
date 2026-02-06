import SwiftUI

enum StreamState: Hashable {
    case connecting
    case online
    case closing
    case offline
    
    var title: String {
        switch self {
        case .connecting:
            return "Connecting"
        case .online:
            return "Online"
        case .closing:
            return "Closing"
        case .offline:
            return "Offline"
        }
    }
    
    var backgroundColor: Color {
        switch self {
        case .connecting:
            return .blue
        case .online:
            return .green
        case .closing:
            return .blue
        case .offline:
            return .red
        }
    }
    
    var titleColor: Color {
        switch self {
        case .connecting:
            return .white
        case .online:
            return .white
        case .closing:
            return .white
        case .offline:
            return .white
        }
    }
}
