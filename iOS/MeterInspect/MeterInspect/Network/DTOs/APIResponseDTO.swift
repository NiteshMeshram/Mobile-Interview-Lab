import Foundation

struct APIResponseDTO<T: Decodable & Sendable>: Decodable, Sendable {
    let status: String
    let data: T
}
