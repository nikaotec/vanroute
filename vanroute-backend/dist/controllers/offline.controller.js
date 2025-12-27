import { OfflineService } from '../services/offline.service.js';
export class OfflineController {
    static async prepare(req, res, next) {
        try {
            const result = await OfflineService.prepareDownload(req.body);
            // In a real app, this would start a background job and return a job ID.
            // For this synchronous "prepare" phase (generating metadata), we return data directly.
            res.json(result);
        }
        catch (error) {
            next(error);
        }
    }
    static async getRegions(req, res, next) {
        res.json([]);
    }
    static async getStatus(req, res, next) {
        // Mock status for now
        res.json({ status: 'completed', progress: 100 });
    }
    static async download(req, res, next) {
        res.json({ message: 'Download initiated' });
    }
    static async getRegionDetails(req, res, next) {
        try {
            const result = await OfflineService.getRegionDetails(req.params.id);
            res.json(result);
        }
        catch (error) {
            next(error);
        }
    }
}
