
import { S3Client } from "@aws-sdk/client-s3";

const accountId = process.env.R2_ACCOUNT_ID;
const accessKeyId = process.env.R2_ACCESS_KEY_ID;
const secretAccessKey = process.env.R2_SECRET_ACCESS_KEY;
const endpoint = process.env.R2_ENDPOINT;

if (!accountId || !accessKeyId || !secretAccessKey || !endpoint) {
    throw new Error("Missing required Cloudflare R2 environment variables");
}

const r2Client = new S3Client({
    region: process.env.R2_REGION ?? "auto",
    endpoint,
    credentials: {
        accessKeyId,
        secretAccessKey,
    },
});

export default r2Client;
