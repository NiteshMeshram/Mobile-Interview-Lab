# MeterInspect Backend

Backend API for the MeterInspect application, built with Node.js, Express, TypeScript and MongoDB Atlas.

## Tech Stack

- Node.js
- Express.js
- TypeScript
- MongoDB Atlas
- Mongoose
- Multer (for video uploads)

## Prerequisites

Install the following before setting up the backend:

- Node.js 20 or later
- npm (comes with Node.js)
- A MongoDB Atlas account

## 1. Clone the Repository

Clone the project and navigate to the backend directory:

```bash
git clone https://github.com/NiteshMeshram/Mobile-Interview-Lab/tree/main/iOS/MeterInspect
cd MeterInspect/backend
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

## 4. Configure Environment Variables

Create a `.env` file inside the `backend` directory.

You can copy the example file:

```bash
cp .env.example .env
```

Configure the following values in `backend/.env`:

```env
PORT=3000
MONGODB_URI=mongodb+srv://<username>:<password>@<cluster-url>/<database-name>?retryWrites=true&w=majority
```

Replace the placeholders with your MongoDB Atlas connection details. If your password contains special characters, URL-encode them before using them in the connection string.

**Security:** The `.env` file contains secrets and must never be committed. The backend `.gitignore` excludes it.

## 5. Run the Backend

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

## 6. Verify the API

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

## 7. Available npm Scripts

| Command | Description |
|---|---|
| `npm run dev` | Start the development server with file watching |
| `npm run typecheck` | Run TypeScript type checking |
| `npm run build` | Compile TypeScript into the `dist` directory |
| `npm start` | Start the compiled application |

Before committing backend changes, run:

```bash
npm run typecheck
npm run build
```

## 8. Connecting from the iOS App

The API base URL depends on where the iOS app is running:

| Environment | Base URL |
|---|---|
| iOS Simulator on the same Mac | `http://localhost:3000` |
| Physical iPhone on the same Wi-Fi network | `http://<your-mac-local-ip>:3000` |

For a physical device, ensure the Mac and iPhone are on the same network and that the Mac firewall permits the connection.

Use HTTPS and appropriate transport security configuration for production. Do not treat this local development setup as production-ready.

## 9. Project Structure

```text
backend/
├── src/
│   ├── config/          # Database configuration
│   ├── models/          # MongoDB models
│   ├── controllers/     # HTTP request handlers
│   ├── routes/          # API routes
│   ├── services/        # Business logic
│   ├── middleware/      # Express middleware
│   ├── validators/      # Request validation
│   ├── utils/           # Shared utilities
│   ├── app.ts           # Express application
│   └── server.ts        # Server entry point
├── tests/               # Backend tests
├── .env.example         # Environment variable template
├── .env                 # Local secrets (not committed)
├── .gitignore
├── package.json
├── package-lock.json
└── tsconfig.json
```

## Notes

- MongoDB Atlas is used as the database provider.
- Never commit `.env`, database credentials, or other secrets.
- `node_modules`, compiled output and uploaded files should not be committed.
- The backend is under active development; API endpoints and features will be documented as they are implemented.
