
import mongoose from "mongoose";

export const connectDatabase = async (): Promise<void> => {
    const mongoURI = process.env.MONGODB_URI;

    if (!mongoURI) {
        throw new Error("MONGODB_URI is not configured");
    }

    try {
        await mongoose.connect(mongoURI);
        console.log("MongoDB connected successfully");
    } catch (error) {
        console.error("MongoDB connection failed:", error);
        throw error;
    }
};

export const disconnectDatabase = async (): Promise<void> => {
    await mongoose.disconnect();
    console.log("MongoDB disconnected");
};
