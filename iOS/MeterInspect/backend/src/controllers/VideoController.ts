
import { randomUUID } from "node:crypto";
import type { Request, Response } from "express";

import InspectionModel from "../models/Inspection.js";
import VideoStorageService from "../services/VideoStorageService.js";

const ALLOW_VIDEO_REPLACEMENT =
    process.env.ALLOW_VIDEO_REPLACEMENT === "true";

class VideoController {
    async upload(req: Request, res: Response): Promise<void> {
        let newObjectKey: string | undefined;

        try {
            const { id } = req.params;
            const file = req.file;

            if (!id) {
                res.status(400).json({
                    status: "error",
                    message: "Inspection ID is required",
                });
                return;
            }

            if (!file) {
                res.status(400).json({
                    status: "error",
                    message: "Video file is required",
                });
                return;
            }

            const inspection = await InspectionModel.findOne({ id });

            if (!inspection) {
                res.status(404).json({
                    status: "error",
                    message: "Inspection not found",
                });
                return;
            }

            const oldObjectKey = inspection.videoObjectKey;

            if (oldObjectKey && !ALLOW_VIDEO_REPLACEMENT) {
                res.status(409).json({
                    status: "error",
                    message: "This inspection already has a video",
                });
                return;
            }

            // Generate a unique key for every upload.
            newObjectKey = `inspections/${id}/${randomUUID()}.mp4`;

            // Upload the new video to Cloudflare R2.
            await VideoStorageService.upload(
                newObjectKey,
                file.buffer,
                file.mimetype
            );

            // Update MongoDB only after the R2 upload succeeds.
            const updatedInspection =
                await InspectionModel.findOneAndUpdate(
                    { id },
                    {
                        $set: {
                            videoObjectKey: newObjectKey,
                            videoFileName: file.originalname,
                            videoContentType: file.mimetype,
                            videoFileSize: file.size,
                            videoUploadedAt: new Date(),
                        },
                    },
                    {
                        returnDocument: "after",
                        runValidators: true,
                    }
                );

            if (!updatedInspection) {
                throw new Error(
                    "Inspection could not be updated after video upload"
                );
            }

            // Delete the previous video only after the new video
            // has been uploaded and its metadata has been saved.
            if (oldObjectKey && ALLOW_VIDEO_REPLACEMENT) {
                try {
                    await VideoStorageService.delete(oldObjectKey);
                } catch (cleanupError) {
                    // The new video is already saved successfully.
                    // Do not report the upload as failed because cleanup failed.
                    console.error(
                        "Failed to delete previous R2 video:",
                        cleanupError
                    );
                }
            }

            res.status(200).json({
                status: "success",
                message: "Video uploaded successfully",
                video: {
                    inspectionID: id,
                    objectKey: updatedInspection.videoObjectKey,
                    fileName: updatedInspection.videoFileName,
                    contentType: updatedInspection.videoContentType,
                    fileSize: updatedInspection.videoFileSize,
                    uploadedAt: updatedInspection.videoUploadedAt,
                },
            });
        } catch (error) {
            // Remove the newly uploaded object if the database update fails.
            if (newObjectKey) {
                try {
                    await VideoStorageService.delete(newObjectKey);
                } catch (cleanupError) {
                    console.error(
                        "Failed to clean up new R2 video:",
                        cleanupError
                    );
                }
            }

            console.error("Video upload failed:", error);

            res.status(500).json({
                status: "error",
                message: "Failed to upload video",
            });
        }
    }

     /**
     * Verifies video metadata in MongoDB against the actual R2 object.
     * This endpoint is read-only.
     */
    async verify(req: Request, res: Response): Promise<void> {
        try {
            const { id } = req.params;

            if (!id) {
                res.status(400).json({
                    status: "error",
                    message: "Inspection ID is required",
                });
                return;
            }

            // Step 1: Fetch inspection from MongoDB.
            const inspection = await InspectionModel.findOne({ id });

            if (!inspection) {
                res.status(404).json({
                    status: "error",
                    message: "Inspection not found",
                });
                return;
            }

            // Step 2: Verify video metadata exists in MongoDB.
            if (
                !inspection.videoObjectKey ||
                !inspection.videoFileName ||
                !inspection.videoContentType ||
                inspection.videoFileSize == null ||
                !inspection.videoUploadedAt
            ) {
                res.status(404).json({
                    status: "error",
                    message: "Video metadata not found in MongoDB",
                    verification: {
                        mongodb: {
                            exists: false,
                        },
                        cloudflareR2: {
                            checked: false,
                        },
                    },
                });
                return;
            }

            // Step 3: Check the actual object in Cloudflare R2.
            const r2Metadata =
                await VideoStorageService.getMetadata(
                    inspection.videoObjectKey
                );

            if (!r2Metadata) {
                res.status(200).json({
                    status: "success",
                    message: "Video verification completed",
                    verification: {
                        mongodb: {
                            exists: true,
                            objectKey: inspection.videoObjectKey,
                            fileName: inspection.videoFileName,
                            contentType: inspection.videoContentType,
                            fileSize: inspection.videoFileSize,
                            uploadedAt: inspection.videoUploadedAt,
                        },
                        cloudflareR2: {
                            exists: false,
                        },
                        metadataMatches: false,
                    },
                });
                return;
            }

            // Step 4: Compare MongoDB and R2 metadata.
            const metadataMatches =
                r2Metadata.contentType ===
                    inspection.videoContentType &&
                r2Metadata.contentLength ===
                    inspection.videoFileSize;

            res.status(200).json({
                status: "success",
                message: "Video verification completed",
                verification: {
                    mongodb: {
                        exists: true,
                        objectKey: inspection.videoObjectKey,
                        fileName: inspection.videoFileName,
                        contentType: inspection.videoContentType,
                        fileSize: inspection.videoFileSize,
                        uploadedAt: inspection.videoUploadedAt,
                    },
                    cloudflareR2: {
                        exists: true,
                        contentType: r2Metadata.contentType,
                        fileSize: r2Metadata.contentLength,
                        lastModified: r2Metadata.lastModified,
                        etag: r2Metadata.etag,
                    },
                    metadataMatches,
                },
            });
        } catch (error) {
            console.error("Video verification failed:", error);

            res.status(500).json({
                status: "error",
                message: "Failed to verify video",
            });
        }
    }
}

export default new VideoController();
