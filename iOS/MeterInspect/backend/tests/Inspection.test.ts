
import "dotenv/config";
import mongoose from "mongoose";
import request from "supertest";
import { beforeAll, afterAll, afterEach, describe, expect, it } from "vitest";

import app from "../src/app.js";
import InspectionModel from "../src/models/Inspection.js";

const TEST_DATABASE_NAME = "meterinspect-test";
const testInspectionIds: string[] = [];

const createInspectionPayload = (id: string) => ({
    id,
    meterID: "7c7b6f20-9a11-4b51-8c2d-123456789002",
    readings: 1250.75,
    inspectionDate: "2026-12-08T09:30:00.000Z",
});

beforeAll(async () => {
    const testURI = process.env.MONGODB_TEST_URI;

    if (!testURI) {
        throw new Error("MONGODB_TEST_URI is not configured");
    }

    await mongoose.connect(testURI);

    const connectedDatabaseName = mongoose.connection.db?.databaseName;

    if (connectedDatabaseName !== TEST_DATABASE_NAME) {
        await mongoose.disconnect();

        throw new Error(
            `Unsafe test database: expected "${TEST_DATABASE_NAME}", ` +
            `connected to "${connectedDatabaseName ?? "unknown"}"`
        );
    }
});

afterEach(async () => {
    if (testInspectionIds.length > 0) {
        await InspectionModel.deleteMany({
            id: { $in: testInspectionIds },
        });

        testInspectionIds.length = 0;
    }
});

afterAll(async () => {
    await mongoose.disconnect();
});

describe("Inspection API", () => {
    it("should create an inspection", async () => {
        const id = `automated-test-${crypto.randomUUID()}`;
        testInspectionIds.push(id);

        const response = await request(app)
            .post("/api/inspections")
            .send(createInspectionPayload(id));

        expect(response.status).toBe(201);
        expect(response.body.status).toBe("success");
        expect(response.body.data.id).toBe(id);
        expect(response.body.data.meterID).toBe(
            "7c7b6f20-9a11-4b51-8c2d-123456789002"
        );
        expect(response.body.data.readings).toBe(1250.75);
    });

    it("should fetch all inspections", async () => {
        const id = `automated-test-${crypto.randomUUID()}`;
        testInspectionIds.push(id);

        await request(app)
            .post("/api/inspections")
            .send(createInspectionPayload(id))
            .expect(201);

        const response = await request(app)
            .get("/api/inspections");

        expect(response.status).toBe(200);
        expect(response.body.status).toBe("success");
        expect(Array.isArray(response.body.data)).toBe(true);

        expect(
            response.body.data.some(
                (inspection: { id: string }) => inspection.id === id
            )
        ).toBe(true);
    });

    it("should fetch an inspection by ID", async () => {
        const id = `automated-test-${crypto.randomUUID()}`;
        testInspectionIds.push(id);

        await request(app)
            .post("/api/inspections")
            .send(createInspectionPayload(id))
            .expect(201);

        const response = await request(app)
            .get(`/api/inspections/${id}`);

        expect(response.status).toBe(200);
        expect(response.body.status).toBe("success");
        expect(response.body.data.id).toBe(id);
    });

    it("should update an existing inspection", async () => {
        const id = `automated-test-${crypto.randomUUID()}`;
        testInspectionIds.push(id);

        await request(app)
            .post("/api/inspections")
            .send(createInspectionPayload(id))
            .expect(201);

        const updatedPayload = {
            ...createInspectionPayload(id),
            readings: 1350.5,
            inspectionDate: "2026-12-08T10:30:00.000Z",
        };

        const response = await request(app)
            .put(`/api/inspections/${id}`)
            .send(updatedPayload);

        expect(response.status).toBe(200);
        expect(response.body.status).toBe("success");
        expect(response.body.data.readings).toBe(1350.5);
    });

    it("should reject an invalid inspection payload", async () => {
        const response = await request(app)
            .post("/api/inspections")
            .send({
                id: "",
                meterID: "",
                readings: "invalid",
                inspectionDate: "invalid-date",
            });

        expect(response.status).toBe(400);
        expect(response.body.status).toBe("error");
    });

    it("should reject duplicate inspection IDs", async () => {
        const id = `automated-test-${crypto.randomUUID()}`;
        testInspectionIds.push(id);

        const payload = createInspectionPayload(id);

        await request(app)
            .post("/api/inspections")
            .send(payload)
            .expect(201);

        const response = await request(app)
            .post("/api/inspections")
            .send(payload);

        expect(response.status).toBe(409);
        expect(response.body.status).toBe("error");
    });

    it("should return 404 when an inspection does not exist", async () => {
        const id = `automated-test-${crypto.randomUUID()}`;

        const response = await request(app)
            .get(`/api/inspections/${id}`);

        expect(response.status).toBe(404);
        expect(response.body.status).toBe("error");
    });

    it("should return 404 when updating a non-existing inspection", async () => {
        const id = `automated-test-${crypto.randomUUID()}`;

        const response = await request(app)
            .put(`/api/inspections/${id}`)
            .send(createInspectionPayload(id));

        expect(response.status).toBe(404);
        expect(response.body.status).toBe("error");
    });
});
