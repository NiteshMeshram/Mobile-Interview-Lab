
import multer from "multer";

const MAX_VIDEO_SIZE = 100 * 1024 * 1024; // 100 MB

const videoUpload = multer({
    storage: multer.memoryStorage(),
    limits: {
        fileSize: MAX_VIDEO_SIZE,
        files: 1,
    },
    fileFilter: (_req, file, callback) => {
        if (file.mimetype !== "video/mp4") {
            callback(new Error("Only MP4 video files are allowed"));
            return;
        }

        callback(null, true);
    },
});

export default videoUpload;
