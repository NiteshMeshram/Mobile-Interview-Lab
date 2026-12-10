
import "dotenv/config";

import { existsSync } from "node:fs";
import mongoose from "mongoose";
import request from "supertest";
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { HeadObjectCommand } from "@aws-sdk/client-s3";

const RUN_INTEGRATION =
    process.env.RUN_R2_INTEGRATION === "true";

describe.skipIf(!RUN_INTEGRATION)(
    "Video Upload - Cloudflare R2 Integration",
    () => {
        let app: (typeof import("../src/app.js"))["default"];
        let InspectionModel:
            (typeof import("../src/models/Inspection.js"))["default"];
        let VideoStorageService:
            (typeof import("../src/services/VideoStorageService.js"))["default"];
        let r2Client:
            (typeof import("../src/config/storage.js"))["default"];

        let inspectionID: string;
        let uploadedObjectKey: string | undefined;
        let videoPath: string;

        beforeAll(async () => {
            const mongoURI = process.env.MONGODB_TEST_URI;
            const bucketName = process.env.R2_BUCKET_NAME;
            videoPath = process.env.R2_TEST_VIDEO_PATH ?? "";

            if (!mongoURI) {
                throw new Error("MONGODB_TEST_URI is required");
            }

            if (!bucketName) {
                throw new Error("R2_BUCKET_NAME is required");
            }

            if (!videoPath || !existsSync(videoPath)) {
                throw new Error(
                    "Set R2_TEST_VIDEO_PATH to an existing MP4 file"
                );
            }

            if (!videoPath.toLowerCase().endsWith(".mp4")) {
                throw new Error("R2_TEST_VIDEO_PATH must point to an MP4 file");
            }

            const databaseName = new URL(mongoURI).pathname.replace(/^\/+/, "");

            if (databaseName !== "meterinspect-test") {
                throw new Error(
                    `Integration tests must use meterinspect-test. Found: ${databaseName}`
                );
            }

            await mongoose.connect(mongoURI);

            // Import after dotenv configuration so R2 environment
            // variables are available when the client is initialized.
            const [
                appModule,
                inspectionModule,
                storageModule,
                r2Module,
            ] = await Promise.all([
                import("../src/app.js"),
                import("../src/models/Inspection.js"),
                import("../src/services/VideoStorageService.js"),
                import("../src/config/storage.js"),
            ]);

            app = appModule.default;
            InspectionModel = inspectionModule.default;
            VideoStorageService = storageModule.default;
            r2Client = r2Module.default;

            inspectionID = crypto.randomUUID();

            await InspectionModel.create({
                id: inspectionID,
                meterID: crypto.randomUUID(),
                readings: mongoose.Types.Decimal128.fromString("123.45"),
                inspectionDate: new Date(),
            });
        }, 30000);

        afterAll(async () => {
            // Remove the uploaded R2 object first.
            if (uploadedObjectKey && VideoStorageService) {
                try {
                    await VideoStorageService.delete(uploadedObjectKey);
                    console.log("Temporary R2 video deleted");
                } catch (error) {
                    console.error(
                        "Failed to delete temporary R2 video:",
                        error
                    );
                }
            }

            // Remove the temporary MongoDB inspection.
            if (inspectionID && InspectionModel) {
                await InspectionModel.deleteOne({
                    id: inspectionID,
                });
            }

            await mongoose.disconnect();
        }, 30000);

        it(
            "should upload a real MP4 to R2 and save its metadata in MongoDB",
            async () => {
                const response = await request(app)
                    .post(`/api/inspections/${inspectionID}/video`)
                    .attach("video", videoPath, {
                        contentType: "video/mp4",
                    });

                expect(response.status).toBe(200);
                expect(response.body.status).toBe("success");

                uploadedObjectKey = response.body.video.objectKey;

                expect(uploadedObjectKey).toBeTruthy();
                expect(response.body.video.inspectionID).toBe(
                    inspectionID
                );
                expect(response.body.video.contentType).toBe(
                    "video/mp4"
                );
                expect(response.body.video.fileSize).toBeGreaterThan(0);

                // Verify that the uploaded object actually exists in R2.
                const headResponse = await r2Client.send(
                    new HeadObjectCommand({
                        Bucket: process.env.R2_BUCKET_NAME,
                        Key: uploadedObjectKey,
                    })
                );

                expect(headResponse.ContentLength).toBeGreaterThan(0);
                expect(headResponse.ContentType).toBe("video/mp4");

                // Verify the video metadata was persisted in MongoDB.
                const savedInspection =
                    await InspectionModel.findOne({
                        id: inspectionID,
                    });

                expect(savedInspection).not.toBeNull();
                expect(savedInspection?.videoObjectKey).toBe(
                    uploadedObjectKey
                );
                expect(savedInspection?.videoFileName).toBeTruthy();
                expect(savedInspection?.videoContentType).toBe(
                    "video/mp4"
                );
                expect(savedInspection?.videoFileSize).toBe(
                    headResponse.ContentLength
                );
                expect(savedInspection?.videoUploadedAt).toBeInstanceOf(
                    Date
                );
            },
            60000
        );
    }
);
