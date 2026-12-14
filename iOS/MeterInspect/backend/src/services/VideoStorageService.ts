
import {
    PutObjectCommand,
    DeleteObjectCommand,
    HeadObjectCommand,
} from "@aws-sdk/client-s3";

import r2Client from "../config/storage.js";

const bucketName = process.env.R2_BUCKET_NAME;

if (!bucketName) {
    throw new Error("Missing R2_BUCKET_NAME environment variable");
}

class VideoStorageService {
    /**
     * Uploads a video file to the configured Cloudflare R2 bucket.
     */
    async upload(
        objectKey: string,
        fileBuffer: Buffer,
        contentType: string
    ): Promise<void> {
        const command = new PutObjectCommand({
            Bucket: bucketName,
            Key: objectKey,
            Body: fileBuffer,
            ContentType: contentType,
        });

        await r2Client.send(command);
    }

    /**
     * Checks whether a video exists in Cloudflare R2
     * and retrieves its object metadata.
     */
    async getMetadata(objectKey: string): Promise<{
        contentType?: string;
        contentLength?: number;
        lastModified?: Date;
        etag?: string;
    } | null> {
        const command = new HeadObjectCommand({
            Bucket: bucketName,
            Key: objectKey,
        });

        try {
            const result = await r2Client.send(command);

            return {
                contentType: result.ContentType,
                contentLength: result.ContentLength,
                lastModified: result.LastModified,
                etag: result.ETag,
            };
        } catch (error) {
            const statusCode = (
                error as { $metadata?: { httpStatusCode?: number } }
            ).$metadata?.httpStatusCode;

            if (statusCode === 404) {
                return null;
            }

            throw error;
        }
    }

    /**
     * Deletes a video object from Cloudflare R2.
     */
    async delete(objectKey: string): Promise<void> {
        const command = new DeleteObjectCommand({
            Bucket: bucketName,
            Key: objectKey,
        });

        await r2Client.send(command);
    }
}

export default new VideoStorageService();
