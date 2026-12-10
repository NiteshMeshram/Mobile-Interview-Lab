
import "dotenv/config";

import mongoose from "mongoose";
import { randomUUID } from "node:crypto";
import request from "supertest";
import {
    afterAll,
    afterEach,
    beforeAll,
    describe,
    expect,
    it,
    vi,
} from "vitest";

import InspectionModel from "../src/models/Inspection.js";
import VideoStorageService from "../src/services/VideoStorageService.js";

// Mock Cloudflare R2. No real storage operations will happen.
vi.mock("../src/services/VideoStorageService.js", () => ({
    default: {
        upload: vi.fn(),
        delete: vi.fn(),
    },
}));

const MONGODB_TEST_URI = process.env.MONGODB_TEST_URI;

if (!MONGODB_TEST_URI) {
    throw new Error("MONGODB_TEST_URI is not configured");
}

const originalReplacementSetting =
    process.env.ALLOW_VIDEO_REPLACEMENT;

const testInspectionIDs: string[] = [];

const sampleVideo = Buffer.from("mock-mp4-video-content");

async function loadApp(allowReplacement = false) {
    process.env.ALLOW_VIDEO_REPLACEMENT =
        String(allowReplacement);

    // Reload the controller so it reads the current feature flag.
    vi.resetModules();

    const appModule = await import("../src/app.js");

    return appModule.default;
}

async function createInspection(
    videoObjectKey: string | null = null
): Promise<string> {
    const id = randomUUID();

    await InspectionModel.create({
        id,
        meterID: randomUUID(),
        readings: 123.45,
        inspectionDate: new Date(),
        videoObjectKey,
        videoFileName: videoObjectKey ? "existing.mp4" : null,
        videoContentType: videoObjectKey ? "video/mp4" : null,
        videoFileSize: videoObjectKey ? 1024 : null,
        videoUploadedAt: videoObjectKey ? new Date() : null,
    });

    testInspectionIDs.push(id);

    return id;
}

describe("Inspection Video Upload API", () => {
    beforeAll(async () => {
        await mongoose.connect(MONGODB_TEST_URI!);

        const databaseName = mongoose.connection.db?.databaseName;

        if (databaseName !== "meterinspect-test") {
            throw new Error(
                `Tests must use meterinspect-test. Connected to: ${databaseName}`
            );
        }
    });

    afterEach(async () => {
        if (testInspectionIDs.length > 0) {
            await InspectionModel.deleteMany({
                id: { $in: testInspectionIDs },
            });

            testInspectionIDs.length = 0;
        }

        vi.clearAllMocks();
        vi.restoreAllMocks();
    });

    afterAll(async () => {
        if (originalReplacementSetting === undefined) {
            delete process.env.ALLOW_VIDEO_REPLACEMENT;
        } else {
            process.env.ALLOW_VIDEO_REPLACEMENT =
                originalReplacementSetting;
        }

        await mongoose.disconnect();
    });

    it("should upload a video successfully", async () => {
        const app = await loadApp(false);
        const inspectionID = await createInspection();

        vi.mocked(VideoStorageService.upload).mockResolvedValue(
            undefined
        );

        const response = await request(app)
            .post(`/api/inspections/${inspectionID}/video`)
            .attach("video", sampleVideo, {
                filename: "meter.mp4",
                contentType: "video/mp4",
            });

        expect(response.status).toBe(200);
        expect(response.body.status).toBe("success");
        expect(response.body.message).toBe(
            "Video uploaded successfully"
        );

        expect(VideoStorageService.upload).toHaveBeenCalledTimes(1);

        const updatedInspection =
            await InspectionModel.findOne({ id: inspectionID });

        expect(updatedInspection?.videoObjectKey).toBe(
            response.body.video.objectKey
        );
        expect(updatedInspection?.videoFileName).toBe("meter.mp4");
        expect(updatedInspection?.videoContentType).toBe("video/mp4");
        expect(updatedInspection?.videoFileSize).toBe(sampleVideo.length);
        expect(updatedInspection?.videoUploadedAt).not.toBeNull();
    });

    it("should return 404 when inspection does not exist", async () => {
        const app = await loadApp(false);

        const response = await request(app)
            .post(`/api/inspections/${randomUUID()}/video`)
            .attach("video", sampleVideo, {
                filename: "meter.mp4",
                contentType: "video/mp4",
            });

        expect(response.status).toBe(404);
        expect(response.body.message).toBe("Inspection not found");

        expect(VideoStorageService.upload).not.toHaveBeenCalled();
    });

    it("should return 400 when video file is missing", async () => {
        const app = await loadApp(false);
        const inspectionID = await createInspection();

        const response = await request(app)
            .post(`/api/inspections/${inspectionID}/video`);

        expect(response.status).toBe(400);
        expect(response.body.message).toBe("Video file is required");

        expect(VideoStorageService.upload).not.toHaveBeenCalled();
    });

    it("should reject a second video when replacement is disabled", async () => {
        const app = await loadApp(false);

        const oldObjectKey =
            `inspections/${randomUUID()}/existing.mp4`;

        const inspectionID = await createInspection(oldObjectKey);

        const response = await request(app)
            .post(`/api/inspections/${inspectionID}/video`)
            .attach("video", sampleVideo, {
                filename: "replacement.mp4",
                contentType: "video/mp4",
            });

        expect(response.status).toBe(409);
        expect(response.body.message).toBe(
            "This inspection already has a video"
        );

        expect(VideoStorageService.upload).not.toHaveBeenCalled();
        expect(VideoStorageService.delete).not.toHaveBeenCalled();

        const inspection =
            await InspectionModel.findOne({ id: inspectionID });

        expect(inspection?.videoObjectKey).toBe(oldObjectKey);
    });

    it("should replace an existing video when replacement is enabled", async () => {
        const app = await loadApp(true);

        const oldObjectKey =
            `inspections/${randomUUID()}/existing.mp4`;

        const inspectionID = await createInspection(oldObjectKey);

        vi.mocked(VideoStorageService.upload).mockResolvedValue(
            undefined
        );

        vi.mocked(VideoStorageService.delete).mockResolvedValue(
            undefined
        );

        const response = await request(app)
            .post(`/api/inspections/${inspectionID}/video`)
            .attach("video", sampleVideo, {
                filename: "replacement.mp4",
                contentType: "video/mp4",
            });

        expect(response.status).toBe(200);

        expect(VideoStorageService.upload).toHaveBeenCalledTimes(1);
        expect(VideoStorageService.delete).toHaveBeenCalledWith(
            oldObjectKey
        );

        const updatedInspection =
            await InspectionModel.findOne({ id: inspectionID });

        expect(updatedInspection?.videoObjectKey).toBe(
            response.body.video.objectKey
        );

        expect(updatedInspection?.videoObjectKey).not.toBe(
            oldObjectKey
        );

        expect(updatedInspection?.videoFileName).toBe(
            "replacement.mp4"
        );
    });

    it("should return 500 when R2 upload fails", async () => {
        const app = await loadApp(false);
        const inspectionID = await createInspection();

        vi.mocked(VideoStorageService.upload).mockRejectedValue(
            new Error("R2 upload failed")
        );

        vi.mocked(VideoStorageService.delete).mockResolvedValue(
            undefined
        );

        const response = await request(app)
            .post(`/api/inspections/${inspectionID}/video`)
            .attach("video", sampleVideo, {
                filename: "meter.mp4",
                contentType: "video/mp4",
            });

        expect(response.status).toBe(500);
        expect(response.body.message).toBe("Failed to upload video");

        const inspection =
            await InspectionModel.findOne({ id: inspectionID });

        expect(inspection?.videoObjectKey).toBeNull();
    });

    it("should clean up the new R2 video when MongoDB update fails", async () => {
        const app = await loadApp(false);
        const inspectionID = await createInspection();

        vi.mocked(VideoStorageService.upload).mockResolvedValue(
            undefined
        );

        vi.mocked(VideoStorageService.delete).mockResolvedValue(
            undefined
        );

        const updateSpy = vi
            .spyOn(InspectionModel, "findOneAndUpdate")
            .mockRejectedValueOnce(
                new Error("MongoDB update failed")
            );

        const response = await request(app)
            .post(`/api/inspections/${inspectionID}/video`)
            .attach("video", sampleVideo, {
                filename: "meter.mp4",
                contentType: "video/mp4",
            });

        expect(response.status).toBe(500);

        expect(VideoStorageService.upload).toHaveBeenCalledTimes(1);
        expect(VideoStorageService.delete).toHaveBeenCalledTimes(1);

        const uploadedObjectKey =
            vi.mocked(VideoStorageService.upload).mock.calls[0][0];

        expect(VideoStorageService.delete).toHaveBeenCalledWith(
            uploadedObjectKey
        );

        expect(updateSpy).toHaveBeenCalledTimes(1);

        const inspection =
            await InspectionModel.findOne({ id: inspectionID });

        expect(inspection?.videoObjectKey).toBeNull();
    });

    it("should reject videos larger than 100 MB", async () => {
    const app = await loadApp(false);
    const inspectionID = await createInspection();

    const largeVideo = Buffer.alloc(100 * 1024 * 1024 + 1);

    const response = await request(app)
        .post(`/api/inspections/${inspectionID}/video`)
        .attach("video", largeVideo, {
            filename: "large.mp4",
            contentType: "video/mp4",
        });

    expect(response.status).toBe(413);
    expect(response.body.message).toContain("100 MB");
});

it("should reject unsupported video formats", async () => {
    const app = await loadApp(false);
    const inspectionID = await createInspection();

    const response = await request(app)
        .post(`/api/inspections/${inspectionID}/video`)
        .attach("video", sampleVideo, {
            filename: "meter.mov",
            contentType: "video/quicktime",
        });

    expect(response.status).toBe(415);
    expect(response.body.message).toBe(
        "Only MP4 video files are allowed"
    );
});

it("should reject multiple video files", async () => {
    const app = await loadApp(false);
    const inspectionID = await createInspection();

    const response = await request(app)
        .post(`/api/inspections/${inspectionID}/video`)
        .attach("video", sampleVideo, {
            filename: "meter1.mp4",
            contentType: "video/mp4",
        })
        .attach("video", sampleVideo, {
            filename: "meter2.mp4",
            contentType: "video/mp4",
        });

    expect(response.status).toBe(400);
    expect(response.body.message).toBe(
    "Only one video file is allowed");
});

});
