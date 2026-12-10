
import InspectionModel from "../models/Inspection.js";

export interface CreateInspectionInput {
    id: string;
    meterID: string;
    readings: number;
    inspectionDate: Date;
}

export interface InspectionResponse {
    id: string;
    meterID: string;
    readings: number;
    inspectionDate: Date;
    createdAt: Date;
    updatedAt: Date;
}

export class InspectionService {
    async create(
        input: CreateInspectionInput
    ): Promise<InspectionResponse> {
        const inspection = await InspectionModel.create({
            id: input.id,
            meterID: input.meterID,
            readings: input.readings,
            inspectionDate: input.inspectionDate,
        });

        return this.toResponse(inspection);
    }

    async fetchAll(): Promise<InspectionResponse[]> {
        const inspections = await InspectionModel.find()
            .sort({ createdAt: -1 })
            .exec();

        return inspections.map((inspection) =>
            this.toResponse(inspection)
        );
    }

    async fetchById(
        id: string
    ): Promise<InspectionResponse | null> {
        const inspection = await InspectionModel.findOne({ id }).exec();

        if (!inspection) {
            return null;
        }

        return this.toResponse(inspection);
    }

    async update(
        id: string,
        input: CreateInspectionInput
    ): Promise<InspectionResponse | null> {
        const inspection = await InspectionModel.findOneAndUpdate(
            { id },
            {
                $set: {
                    meterID: input.meterID,
                    readings: input.readings,
                    inspectionDate: input.inspectionDate,
                },
            },
            {
                returnDocument: "after",
                runValidators: true,
            }
        ).exec();

        return inspection ? this.toResponse(inspection) : null;
    }

    private toResponse(
        inspection: InstanceType<typeof InspectionModel>
    ): InspectionResponse {
        return {
            id: inspection.id,
            meterID: inspection.meterID,
            readings: Number(inspection.readings.toString()),
            inspectionDate: inspection.inspectionDate,
            createdAt: inspection.createdAt,
            updatedAt: inspection.updatedAt,
        };
    }
}

export default new InspectionService();
