
import express, { type Express } from "express";
import cors from "cors";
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

export default app;
