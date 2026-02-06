import Foundation

enum StreamRoute: Codable, Hashable, Identifiable {
    case stream(URL)
    case streamInfo(StreamParameters)
    
    var id: String {
        String(describing: self)
    }
}
