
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
}

export default new VideoController();
