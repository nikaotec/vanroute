import type { Request, Response, NextFunction } from 'express';
import { PrismaClient } from '@prisma/client';
import { OsmImportService } from '../services/import.service.js';
import { AppError } from '../utils/errors.js';

const prisma = new PrismaClient();

export class RegionController {
    static async getAll(req: Request, res: Response, next: NextFunction) {
        try {
            const regions = await prisma.region.findMany({
                orderBy: { name: 'asc' }
            });
            res.json(regions);
        } catch (error) {
            next(error);
        }
    }

    static async prepare(req: Request, res: Response, next: NextFunction) {
        try {
            const { id } = req.params;
            if (!id) throw new AppError('Region ID is required', 400);
            const result = await OsmImportService.importRegion(id);
            res.json({
                message: 'Region data updated successfully',
                ...result
            });
        } catch (error) {
            next(error);
        }
    }

    static async getPois(req: Request, res: Response, next: NextFunction) {
        try {
            const { id } = req.params;

            // Query POIs within the region's BBOX using PostGIS
            const pois = await prisma.$queryRaw`
        SELECT 
          id, 
          osm_id::text as osm_id, 
          type, 
          name, 
          tags,
          ST_X(geom) as longitude,
          ST_Y(geom) as latitude
        FROM pois
        WHERE ST_Within(
          geom, 
          (SELECT bbox FROM regions WHERE id = ${id})
        )
      `;

            res.json(pois);
        } catch (error) {
            next(error);
        }
    }
}
