import { PrismaClient } from '@prisma/client';
import { OverpassService } from './overpass.service.js';
import { AppError } from '../utils/errors.js';

const prisma = new PrismaClient();

export class OsmImportService {
    static async importRegion(regionId: string) {
        const region = await prisma.region.findUnique({ where: { id: regionId } });
        if (!region) throw new AppError('Region not found', 404);

        // Fetch BBOX from PostGIS geom column
        const bboxResult: any[] = await prisma.$queryRaw`
            SELECT 
                ST_YMin(geom) as min_lat, 
                ST_XMin(geom) as min_lon, 
                ST_YMax(geom) as max_lat, 
                ST_XMax(geom) as max_lon
            FROM regions 
            WHERE id = ${regionId}
        `;

        if (!bboxResult || bboxResult.length === 0) {
            throw new AppError('Region BBOX geometry not found', 400);
        }

        const { min_lat, min_lon, max_lat, max_lon } = bboxResult[0];
        const bboxStr = `${min_lat},${min_lon},${max_lat},${max_lon}`;

        console.log(`Starting import for region: ${region.name} (${bboxStr})`);

        const query = OverpassService.buildOfflineQuery(bboxStr);
        const data = await OverpassService.query(query);
        const elements = data.elements || [];

        // 1. Index nodes for way geometry assembly
        const nodesMap = new Map<number, { lat: number, lon: number }>();
        elements.forEach((el: any) => {
            if (el.type === 'node' && el.lat && el.lon) {
                nodesMap.set(el.id, { lat: el.lat, lon: el.lon });
            }
        });

        let poiCount = 0;
        let trailCount = 0;

        for (const element of elements) {
            // Process POIs (Nodes or Ways used as POIs)
            const isPoi = element.tags && (
                element.tags.tourism === 'camp_site' ||
                ['drinking_water', 'spring', 'sanitary_dump_station', 'charging_station', 'parking'].includes(element.tags.amenity)
            );

            if (isPoi) {
                const lat = element.lat || (element.center ? element.center.lat : null) || (element.type === 'way' && element.nodes ? nodesMap.get(element.nodes[0])?.lat : null);
                const lon = element.lon || (element.center ? element.center.lon : null) || (element.type === 'way' && element.nodes ? nodesMap.get(element.nodes[0])?.lon : null);

                if (lat && lon) {
                    await prisma.$executeRaw`
                        INSERT INTO pois (id, osm_id, type, name, tags, updated_at, geom)
                        VALUES (
                            gen_random_uuid(),
                            ${element.id},
                            ${element.tags.tourism || element.tags.amenity},
                            ${element.tags.name || null},
                            ${JSON.stringify(element.tags)},
                            NOW(),
                            ST_SetSRID(ST_MakePoint(${lon}, ${lat}), 4326)
                        )
                        ON CONFLICT (osm_id) DO UPDATE SET
                            type = EXCLUDED.type,
                            name = EXCLUDED.name,
                            tags = EXCLUDED.tags,
                            updated_at = NOW(),
                            geom = EXCLUDED.geom;
                    `;
                    poiCount++;
                }
            }

            // Process Trails (Ways)
            const isTrail = element.type === 'way' && element.tags &&
                ['path', 'track', 'footway', 'bridleway'].includes(element.tags.highway);

            if (isTrail && element.nodes) {
                const coords = element.nodes
                    .map((id: number) => nodesMap.get(id))
                    .filter((n: any) => !!n);

                if (coords.length >= 2) {
                    const wkt = `LINESTRING(${coords.map((c: any) => `${c.lon} ${c.lat}`).join(',')})`;

                    // Insert with simplification (0.0001 is ~10-15m precision, good for mobile)
                    await prisma.$executeRaw`
                        INSERT INTO trails (id, osm_id, type, name, tags, updated_at, geom)
                        VALUES (
                            gen_random_uuid(),
                            ${element.id},
                            ${element.tags.highway},
                            ${element.tags.name || null},
                            ${JSON.stringify(element.tags)},
                            NOW(),
                            ST_SimplifyPreserveTopology(ST_GeomFromText(${wkt}, 4326), 0.0001)
                        )
                        ON CONFLICT (osm_id) DO UPDATE SET
                            type = EXCLUDED.type,
                            name = EXCLUDED.name,
                            tags = EXCLUDED.tags,
                            updated_at = NOW(),
                            geom = EXCLUDED.geom;
                    `;
                    trailCount++;
                }
            }
        }

        // Update region status
        await prisma.region.update({
            where: { id: regionId },
            data: {
                version: { increment: 1 },
                last_update: new Date(),
                status: 'ready'
            },
        });

        return { poiCount, trailCount, newVersion: region.version + 1 };
    }
}
