import Foundation

nonisolated struct InspectionResponseDTO: Codable, Sendable {
    let id: UUID
    let meterID: UUID
    let readings: Decimal
    let inspectionDate: Date
    let createdAt: Date
    let updatedAt: Date
}

