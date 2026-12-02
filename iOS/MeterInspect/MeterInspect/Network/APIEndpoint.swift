import Foundation

enum APIEndpoint {

    case createInspection
    case fetchInspection(id: UUID)
    case fetchInspections
    case updateInspection(id: UUID)
    case uploadInspectionVideo(id: UUID)

    var path: String {
        switch self {
        case .createInspection:
            return "/api/inspections"

        case .fetchInspection(let id):
            return "/api/inspections/\(id)"

        case .fetchInspections:
            return "/api/inspections"

        case .updateInspection(let id):
            return "/api/inspections/\(id)"

        case .uploadInspectionVideo(let id):
            return "/api/inspections/\(id)/video"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .createInspection:
            return .post

        case .fetchInspection, .fetchInspections:
            return .get

        case .updateInspection:
            return .put

        case .uploadInspectionVideo:
            return .post
        }
    }
}

enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"
}

