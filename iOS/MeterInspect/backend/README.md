# MeterInspect Backend

Backend API for the MeterInspect application, built with Node.js, Express, TypeScript, MongoDB Atlas and Cloudflare R2.

## Tech Stack

- Node.js
- Express.js
- TypeScript
- MongoDB Atlas
- Mongoose
- Multer – multipart video upload handling
- Cloudflare R2 – video object storage
- AWS SDK for JavaScript v3 – S3-compatible R2 integration
- Vitest and Supertest – automated API testing

## Prerequisites

Install the following before setting up the backend:

- Node.js 20 or later
- npm (comes with Node.js)
- A MongoDB Atlas account
- A Cloudflare account with R2 access

## 1. Clone the Repository

Clone the repository and navigate to the backend directory:

```bash
git clone https://github.com/NiteshMeshram/Mobile-Interview-Lab.git
cd Mobile-Interview-Lab/iOS/MeterInspect/backend
```

## 2. Install Dependencies

```bash
npm install
```

## 3. Configure MongoDB Atlas

MeterInspect uses MongoDB Atlas for database hosting. A local MongoDB server is not required.

1. Sign in to [MongoDB Atlas](https://www.mongodb.com/atlas).
2. Create a project and a cluster.
3. Create a database user with a username and password.
4. Under Network Access, allow your current public IP address.
5. Open your cluster and select **Connect → Drivers**.
6. Select Node.js and copy the connection string.

Keep database credentials private. Do not commit them to Git.

## 4. Configure Cloudflare R2

MeterInspect uses Cloudflare R2 for storing inspection videos.

### Create an R2 bucket

1. Sign in to the [Cloudflare Dashboard](https://dash.cloudflare.com/).
2. Navigate to **R2 Object Storage**.
3. Create a bucket, for example:

   `meterinspect-dev-videos`

4. Keep public access disabled. The application uses private object storage.

### Generate R2 API credentials

Create an R2 API token with the following permissions:

- Object Read & Write
- Scope restricted to the MeterInspect development bucket

Keep the following credentials available:

- Account ID
- Access Key ID
- Secret Access Key
- Bucket name

The backend uses the AWS SDK S3-compatible client to communicate with Cloudflare R2.

R2 endpoint format:

```text
https://<ACCOUNT_ID>.r2.cloudflarestorage.com
```

Do not expose R2 credentials or enable public bucket access for this development setup.

## 5. Configure Environment Variables

Create a `.env` file inside the `backend` directory.

Copy the example file:

```bash
cp .env.example .env
```

Configure the following values in `backend/.env`:

```env
# Server
PORT=3000

# MongoDB
MONGODB_URI=mongodb+srv://<username>:<password>@<cluster-url>/meterinspect?retryWrites=true&w=majority
MONGODB_TEST_URI=mongodb+srv://<username>:<password>@<cluster-url>/meterinspect-test?retryWrites=true&w=majority

# Cloudflare R2
R2_ACCOUNT_ID=<cloudflare-account-id>
R2_ACCESS_KEY_ID=<r2-access-key-id>
R2_SECRET_ACCESS_KEY=<r2-secret-access-key>
R2_BUCKET_NAME=meterinspect-dev-videos
R2_ENDPOINT=https://<cloudflare-account-id>.r2.cloudflarestorage.com
R2_REGION=auto

# Video replacement
ALLOW_VIDEO_REPLACEMENT=false

# Optional: Real R2 integration test
RUN_R2_INTEGRATION=false
R2_TEST_VIDEO_PATH=demo-video/example.mp4
```

Replace all placeholders with your own configuration.

If your MongoDB password contains special characters, URL-encode them before using the connection string.

### Environment variable descriptions

| Variable | Description |
|---|---|
| `PORT` | Backend server port |
| `MONGODB_URI` | MongoDB development database connection |
| `MONGODB_TEST_URI` | Dedicated MongoDB test database connection |
| `R2_ACCOUNT_ID` | Cloudflare account ID |
| `R2_ACCESS_KEY_ID` | R2 access key |
| `R2_SECRET_ACCESS_KEY` | R2 secret key |
| `R2_BUCKET_NAME` | R2 bucket used for video storage |
| `R2_ENDPOINT` | Cloudflare R2 S3-compatible endpoint |
| `R2_REGION` | R2 region, configured as `auto` |
| `ALLOW_VIDEO_REPLACEMENT` | Controls whether an existing inspection video can be replaced |
| `RUN_R2_INTEGRATION` | Enables the optional real R2 integration test |
| `R2_TEST_VIDEO_PATH` | Path to the sample MP4 used by the integration test |

**Video replacement behaviour:**

- `false`: Rejects a second video upload for an inspection with HTTP 409.
- `true`: Allows video replacement. The previous R2 object is deleted after the new upload and MongoDB metadata update succeed.

The iOS application does not need to pass this configuration. It is controlled by the backend.

**Security:** The `.env` file contains secrets and must never be committed. Ensure the backend `.gitignore` excludes it. Commit `.env.example` with placeholders only.

## 6. Run the Backend

Start the development server:

```bash
npm run dev
```

The server should connect to MongoDB Atlas and start on port `3000`.

Expected console output:

```text
MongoDB connected successfully
MeterInspect API running on port 3000
```

## 7. Verify the API

Open the health endpoint:

```text
http://localhost:3000/health
```

Expected response:

```json
{
  "status": "success",
  "message": "MeterInspect API is running",
  "timestamp": "2026-12-08T07:15:25.184Z"
}
```

The timestamp will vary with each request.

## 8. Video Upload

MeterInspect uses Multer middleware to handle multipart video uploads.

### Multer configuration

| Configuration | Value |
|---|---|
| Storage | In-memory storage |
| Maximum file size | 100 MB |
| Maximum file count | 1 |
| Allowed MIME type | `video/mp4` |
| Multipart field name | `video` |

Multer temporarily holds the uploaded file in memory. The backend then uploads the file buffer to Cloudflare R2.

The MIME type check is an initial validation; it does not independently verify the actual MP4 file signature.

### Video upload endpoint

```http
POST /api/inspections/:id/video
```

**Request type:** `multipart/form-data`

**Form field:**

| Field | Type | Description |
|---|---|---|
| `video` | File | MP4 video file |

Example using cURL:

```bash
curl -X POST \
  http://localhost:3000/api/inspections/<inspection-id>/video \
  -F "video=@example.mp4;type=video/mp4"
```

### Successful response

```json
{
  "status": "success",
  "message": "Video uploaded successfully",
  "video": {
    "inspectionID": "<inspection-id>",
    "objectKey": "inspections/<inspection-id>/<generated-id>.mp4",
    "fileName": "example.mp4",
    "contentType": "video/mp4",
    "fileSize": 1572864,
    "uploadedAt": "2026-12-08T07:15:25.184Z"
  }
}
```

The object key is stored in MongoDB. The video itself is stored in the private Cloudflare R2 bucket.

### Upload validation responses

| HTTP Status | Description |
|---|---|
| `200` | Video uploaded successfully |
| `400` | Missing video or invalid multipart request |
| `404` | Inspection not found |
| `409` | Video already exists and replacement is disabled |
| `413` | Video exceeds the 100 MB limit |
| `415` | Unsupported video MIME type |
| `500` | Upload or persistence failure |

## 9. Testing

MeterInspect uses Vitest and Supertest for automated backend testing.

### Run automated tests

```bash
npm test
```

Run tests in watch mode:

```bash
npm run test:watch
```

The automated test suites cover:

- Inspection CRUD operations.
- Video upload endpoint.
- Upload validation and file-size restrictions.
- Video replacement configuration.
- R2 upload failure handling.
- MongoDB persistence failure handling.
- Temporary object cleanup.

These tests use a mocked video storage service and the dedicated `meterinspect-test` database.

### Real Cloudflare R2 integration test

The project includes a sample MP4 file:

```text
demo-video/example.mp4
```

This file is used to verify the complete video upload flow against a real MongoDB test database and Cloudflare R2 bucket.

Configure the following in `.env`:

```env
RUN_R2_INTEGRATION=true
R2_TEST_VIDEO_PATH=demo-video/example.mp4
```

Run the integration test:

```bash
npx vitest run tests/VideoUpload.integration.test.ts
```

The integration test verifies:

1. Video upload through the inspection API.
2. Successful object storage in Cloudflare R2.
3. Uploaded object existence and content type.
4. Video metadata persistence in MongoDB.
5. Cleanup of the temporary R2 object and test inspection.

**Important:**

- Use a dedicated test MongoDB database named `meterinspect-test`.
- Use a development R2 bucket, not a production bucket.
- Keep R2 integration testing disabled by default.
- If cleanup fails, manually verify and remove the temporary R2 object and MongoDB inspection.

## 10. Available npm Scripts

| Command | Description |
|---|---|
| `npm run dev` | Start the development server with file watching |
| `npm run typecheck` | Run TypeScript type checking |
| `npm run build` | Compile TypeScript into the `dist` directory |
| `npm start` | Start the compiled application |
| `npm test` | Run automated tests |
| `npm run test:watch` | Run tests in watch mode |

Before committing backend changes, run:

```bash
npm run typecheck
npm test
npm run build
```

## 11. Connecting from the iOS App

The API base URL depends on where the iOS app is running:

| Environment | Base URL |
|---|---|
| iOS Simulator on the same Mac | `http://localhost:3000` |
| Physical iPhone on the same Wi-Fi network | `http://<your-mac-local-ip>:3000` |

For a physical device, ensure the Mac and iPhone are on the same network and that the Mac firewall permits the connection.

Use HTTPS and appropriate transport security configuration for production. Do not treat this local development setup as production-ready.

## 12. Project Structure

```text
backend/
├── demo-video/
│   ├── README.md
│   └── example.mp4
├── src/
│   ├── config/
│   │   ├── database.ts
│   │   └── storage.ts
│   ├── models/
│   │   └── Inspection.ts
│   ├── controllers/
│   │   ├── InspectionController.ts
│   │   └── VideoController.ts
│   ├── routes/
│   │   └── InspectionRoutes.ts
│   ├── services/
│   │   ├── InspectionService.ts
│   │   └── VideoStorageService.ts
│   ├── middleware/
│   │   └── VideoUploadMiddleware.ts
│   ├── validators/
│   ├── utils/
│   ├── app.ts
│   └── server.ts
├── tests/
│   ├── Inspection.test.ts
│   ├── VideoUpload.test.ts
│   └── VideoUpload.integration.test.ts
├── .env.example
├── .env
├── .gitignore
├── package.json
├── package-lock.json
└── tsconfig.json
```

## Notes

- MongoDB Atlas is used as the database provider.
- Cloudflare R2 is used for private video object storage.
- Multer handles multipart video uploads with a 100 MB file-size limit.
- Video metadata is stored in MongoDB; video content is stored in R2.
- Video replacement is controlled through a backend environment variable.
- Never commit `.env`, database credentials, or other secrets.
- `node_modules`, compiled output and local uploaded files should not be committed.
- The backend is under active development; API endpoints and features will be documented as they are implemented.