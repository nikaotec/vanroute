import type { Request, Response, NextFunction } from 'express';
import { SearchService } from '../services/search.service.js';
import { AppError } from '../utils/errors.js';

export class SearchController {
    static async search(req: Request, res: Response, next: NextFunction) {
        try {
            const { q } = req.query;
            if (!q || typeof q !== 'string') {
                throw new AppError('Search query is required', 400);
            }

            const results = await SearchService.location(q);
            res.json(results);
        } catch (error) {
            next(error);
        }
    }
}
