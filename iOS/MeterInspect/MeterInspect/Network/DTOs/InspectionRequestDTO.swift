import Foundation

struct InspectionRequestDTO: Codable, Sendable {
    let id: UUID
    let meterID: UUID
    let readings: Decimal
    let inspectionDate: Date

    init(inspection: Inspection) {
        self.id = inspection.id
        self.meterID = inspection.meterID
        self.readings = inspection.readings
        self.inspectionDate = inspection.inspectionDate
    }
}

