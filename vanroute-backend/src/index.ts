import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import { RegionController } from './controllers/region.controller.js';
import { SearchController } from './controllers/search.controller.js';
import { OfflineController } from './controllers/offline.controller.js';
import { AppError } from './utils/errors.js';

dotenv.config();

const app = express();
const port = process.env.PORT || 3000;

app.use(cors());
app.use(express.json());

// API Routes
app.get('/api/regions', RegionController.getAll);
app.post('/api/regions/:id/prepare', RegionController.prepare);
app.get('/api/regions/:id/pois', RegionController.getPois);

// Search & Offline Routes
app.get('/api/search/location', SearchController.search);
app.post('/api/offline/prepare', OfflineController.prepare);
app.get('/api/offline/regions', OfflineController.getRegions);
app.get('/api/offline/regions/:id', OfflineController.getRegionDetails);
app.get('/api/offline/status/:jobId', OfflineController.getStatus);
app.get('/api/offline/download/:jobId', OfflineController.download);

// Error Handling Middleware
app.use((err: any, req: express.Request, res: express.Response, next: express.NextFunction) => {
    const statusCode = err.statusCode || 500;
    res.status(statusCode).json({
        status: 'error',
        message: err.message || 'Internal Server Error'
    });
});

app.listen(port, () => {
    console.log(`Vanlife Backend running on port ${port}`);
});
