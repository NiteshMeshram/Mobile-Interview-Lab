
import "dotenv/config";

import app from "./app.js";
import {
    connectDatabase,
    disconnectDatabase,
} from "./config/database.js";

const PORT = Number(process.env.PORT) || 3000;

const startServer = async (): Promise<void> => {
    try {
        // Connect to MongoDB before starting the server
        await connectDatabase();

        const server = app.listen(PORT, () => {
            console.log(`MeterInspect API running on port ${PORT}`);
        });

        // Graceful shutdown
        const shutdown = async (signal: string): Promise<void> => {
            console.log(`${signal} received. Shutting down...`);

            server.close(async () => {
                try {
                    await disconnectDatabase();
                    process.exit(0);
                } catch (error) {
                    console.error("Shutdown failed:", error);
                    process.exit(1);
                }
            });
        };

        process.once("SIGINT", () => void shutdown("SIGINT"));
        process.once("SIGTERM", () => void shutdown("SIGTERM"));
    } catch (error) {
        console.error("Server startup failed:", error);
        process.exit(1);
    }
};

void startServer();
