
import { Router } from "express";
import InspectionController from "../controllers/InspectionController.js";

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

export default router;
