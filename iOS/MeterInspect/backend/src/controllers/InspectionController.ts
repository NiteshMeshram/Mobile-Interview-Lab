
import type { Request, Response } from "express";
import mongoose from "mongoose";
import InspectionService from "../services/InspectionService.js";

class InspectionController {
    async create(req: Request, res: Response): Promise<void> {
        try {
            const { id, meterID, readings, inspectionDate } = req.body;

            if (!this.isValidPayload(id, meterID, readings, inspectionDate)) {
                res.status(400).json({
                    status: "error",
                    message: "Invalid inspection payload",
                });
                return;
            }

            const inspection = await InspectionService.create({
                id,
                meterID,
                readings: Number(readings),
                inspectionDate: new Date(inspectionDate),
            });

            res.status(201).json({
                status: "success",
                data: inspection,
            });
        } catch (error) {
            if (
                error instanceof mongoose.Error &&
                error.name === "ValidationError"
            ) {
                res.status(400).json({
                    status: "error",
                    message: "Inspection validation failed",
                });
                return;
            }

            if (
                typeof error === "object" &&
                error !== null &&
                "code" in error &&
                error.code === 11000
            ) {
                res.status(409).json({
                    status: "error",
                    message: "Inspection already exists",
                });
                return;
            }

            console.error("Create inspection failed:", error);

            res.status(500).json({
                status: "error",
                message: "Failed to create inspection",
            });
        }
    }

    async fetchAll(_req: Request, res: Response): Promise<void> {
        try {
            const inspections = await InspectionService.fetchAll();

            res.status(200).json({
                status: "success",
                data: inspections,
            });
        } catch (error) {
            console.error("Fetch inspections failed:", error);

            res.status(500).json({
                status: "error",
                message: "Failed to fetch inspections",
            });
        }
    }

    async fetchById(req: Request, res: Response): Promise<void> {
        try {
            const id = req.params.id;

            if (typeof id !== "string" || !id.trim()) {
                res.status(400).json({
                    status: "error",
                    message: "Invalid inspection ID",
                });
                return;
            }

            const inspection = await InspectionService.fetchById(id);

            if (!inspection) {
                res.status(404).json({
                    status: "error",
                    message: "Inspection not found",
                });
                return;
            }

            res.status(200).json({
                status: "success",
                data: inspection,
            });
        } catch (error) {
            console.error("Fetch inspection failed:", error);

            res.status(500).json({
                status: "error",
                message: "Failed to fetch inspection",
            });
        }
    }

    async update(req: Request, res: Response): Promise<void> {
        try {
            const id = req.params.id;

            if (typeof id !== "string" || !id.trim()) {
                res.status(400).json({
                    status: "error",
                    message: "Invalid inspection ID",
                });
                return;
            }

            const { id: bodyId, meterID, readings, inspectionDate } = req.body;

            if (
                bodyId !== id ||
                !this.isValidPayload(bodyId, meterID, readings, inspectionDate)
            ) {
                res.status(400).json({
                    status: "error",
                    message: "Invalid inspection payload",
                });
                return;
            }

            const inspection = await InspectionService.update(id, {
                id,
                meterID,
                readings: Number(readings),
                inspectionDate: new Date(inspectionDate),
            });

            if (!inspection) {
                res.status(404).json({
                    status: "error",
                    message: "Inspection not found",
                });
                return;
            }

            res.status(200).json({
                status: "success",
                data: inspection,
            });
        } catch (error) {
            console.error("Update inspection failed:", error);

            res.status(500).json({
                status: "error",
                message: "Failed to update inspection",
            });
        }
    }

    private isValidPayload(
        id: unknown,
        meterID: unknown,
        readings: unknown,
        inspectionDate: unknown
    ): boolean {
        return (
            typeof id === "string" &&
            id.trim().length > 0 &&
            typeof meterID === "string" &&
            meterID.trim().length > 0 &&
            (typeof readings === "number" ||
                (typeof readings === "string" && readings.trim().length > 0)) &&
            Number.isFinite(Number(readings)) &&
            typeof inspectionDate === "string" &&
            !Number.isNaN(Date.parse(inspectionDate))
        );
    }
}

export default new InspectionController();
