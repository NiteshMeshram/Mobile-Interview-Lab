
import express, { type Express, type Request, type Response, type NextFunction } from "express";
import cors from "cors";
import multer from "multer";

import inspectionRoutes from "./routes/InspectionRoutes.js";

const app: Express = express();

// Middleware
app.use(cors());
app.use(express.json({ limit: "1mb" }));
app.use(express.urlencoded({ extended: true }));

// Routes
app.use("/api/inspections", inspectionRoutes);

// Health check
app.get("/health", (_req, res) => {
    res.status(200).json({
        status: "success",
        message: "MeterInspect API is running",
        timestamp: new Date().toISOString(),
    });
});

// Centralized error handler
app.use(
    (
        error: Error,
        _req: Request,
        res: Response,
        _next: NextFunction
    ) => {
        if (error instanceof multer.MulterError) {
            if (error.code === "LIMIT_FILE_SIZE") {
                res.status(413).json({
                    status: "error",
                    message: "Video file exceeds the maximum allowed size of 100 MB",
                });
                return;
            }

            if (error.code === "LIMIT_FILE_COUNT") {
                res.status(400).json({
                    status: "error",
                    message: "Only one video file is allowed",
                });
                return;
            }

            res.status(400).json({
                status: "error",
                message: error.message,
            });
            return;
        }

        if (error.message === "Only MP4 video files are allowed") {
            res.status(415).json({
                status: "error",
                message: error.message,
            });
            return;
        }

        console.error("Unhandled API error:", error);

        res.status(500).json({
            status: "error",
            message: "Internal server error",
        });
    }
);

export default app;
