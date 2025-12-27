import { Request, Response, NextFunction } from 'express';
import { OfflineService } from '../services/offline.service.js';

export class OfflineController {
    static async prepare(req: Request, res: Response, next: NextFunction) {
        try {
            const result = await OfflineService.prepareDownload(req.body);
            // In a real app, this would start a background job and return a job ID.
            // For this synchronous "prepare" phase (generating metadata), we return data directly.
            res.json(result);
        } catch (error) {
            next(error);
        }
    }

    static async getRegions(req: Request, res: Response, next: NextFunction) {
        res.json([]);
    }

    static async getStatus(req: Request, res: Response, next: NextFunction) {
        // Mock status for now
        res.json({ status: 'completed', progress: 100 });
    }

    static async download(req: Request, res: Response, next: NextFunction) {
        res.json({ message: 'Download initiated' });
    }

    static async getRegionDetails(req: Request, res: Response, next: NextFunction) {
        try {
            const result = await OfflineService.getRegionDetails(req.params.id);
            res.json(result);
        } catch (error) {
            next(error);
        }
    }
}
