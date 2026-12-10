
import { Router } from "express";
import InspectionController from "../controllers/InspectionController.js";
import VideoController from "../controllers/VideoController.js";
import videoUpload from "../middleware/VideoUploadMiddleware.js";

const router = Router();

router.post("/", (req, res) =>
    InspectionController.create(req, res)
);

router.get("/", (req, res) =>
    InspectionController.fetchAll(req, res)
);

router.get("/:id", (req, res) =>
    InspectionController.fetchById(req, res)
);

router.put("/:id", (req, res) =>
    InspectionController.update(req, res)
);

// Inspection video upload API
router.post(
    "/:id/video",
    videoUpload.single("video"),
    (req, res) => VideoController.upload(req, res)
);

// Inspection video verification API
router.get(
    "/:id/video/verify",
    (req, res) => VideoController.verify(req, res)
);

export default router;
