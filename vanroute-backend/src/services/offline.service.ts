import { OverpassService } from './overpass.service.js';
import { AppError } from '../utils/errors.js';

interface DownloadRequest {
    name: string;
    lat: number;
    lon: number;
    preferredRadiusKm?: number;
    type?: string;
}

export class OfflineService {
    static async prepareDownload(data: DownloadRequest) {
        const { lat, lon, preferredRadiusKm = 5, name } = data;

        // Calculate Bounding Box
        // 1 deg lat ~= 111km
        // 1 deg lon ~= 111km * cos(lat)
        const radiusDeltaLat = preferredRadiusKm / 111;
        const radiusDeltaLon = preferredRadiusKm / (111 * Math.cos(lat * (Math.PI / 180)));

        const minLat = lat - radiusDeltaLat;
        const maxLat = lat + radiusDeltaLat;
        const minLon = lon - radiusDeltaLon;
        const maxLon = lon + radiusDeltaLon;

        // Format for Overpass: south,west,north,east
        const bbox = `${minLat},${minLon},${maxLat},${maxLon}`;

        try {
            // Fetch Vector Data
            const overpassData = await OverpassService.query(
                OverpassService.buildOfflineQuery(bbox)
            );

            // Here we would strictly save to PostGIS if fully implemented.
            // For now, we process and return the structure expected by the app.

            return {
                area: {
                    name,
                    bbox: [minLon, minLat, maxLon, maxLat], // format: [minX, minY, maxX, maxY]
                    center: [lon, lat],
                    radiusKm: preferredRadiusKm
                },
                tiles: {
                    minZoom: 10,
                    maxZoom: 16,
                    tileServer: "https://tile.openstreetmap.org/{z}/{x}/{y}.png", // Can be configurable
                    attribution: "© OpenStreetMap contributors"
                },
                vectors: this.processOverpassData(overpassData)
            };
        } catch (error: any) {
            throw new AppError(`Failed to prepare offline area: ${error.message}`, 500);
        }
    }

    private static processOverpassData(data: any) {
        // Basic processing to categorize elements
        const elements = data.elements || [];

        const trails = elements.filter((e: any) =>
            e.type === 'way' && ['path', 'track', 'footway', 'bridleway'].includes(e.tags?.highway)
        );

        const roads = elements.filter((e: any) =>
            e.type === 'way' && ['primary', 'secondary', 'tertiary', 'residential', 'unclassified'].includes(e.tags?.highway)
        );

        const pois = elements.filter((e: any) =>
            (e.tags?.tourism || e.tags?.amenity || e.tags?.natural) && e.type === 'node'
        );

        return {
            trailsCount: trails.length,
            roadsCount: roads.length,
            poisCount: pois.length,
            // In a real scenario with PostGIS, we'd save these and return IDs or lightweight GeoJSON
            // Sending raw OSM JSON to client for now as requested for "Offline Vectors" download
            raw: data // Client will parse and save to SQLite/Hive
        };
    }

    static async checkPackageAvailability(bbox: number[]) {
        const [south, west, north, east] = bbox;
        const bboxStr = `${south},${west},${north},${east}`;

        // Query Overpass for each package type in parallel
        const queries = {
            navigation: `[bbox:${bboxStr}];way[highway~"^(motorway|trunk|primary|secondary|tertiary)"];out count;`,
            rvRestrictions: `[bbox:${bboxStr}];way[maxheight];out count;`,
            trails: `[bbox:${bboxStr}];(way[highway=path];way[highway=footway];relation[route=hiking];);out count;`,
            offroad: `[bbox:${bboxStr}];way[highway~"^(track|path)"][surface~"^(unpaved|gravel|dirt)"];out count;`,
            camping: `[bbox:${bboxStr}];node[tourism=camp_site];out count;`,
            water: `[bbox:${bboxStr}];node[amenity=drinking_water];out count;`,
        };

        try {
            // Execute all queries in parallel
            const results = await Promise.all(
                Object.entries(queries).map(async ([key, query]) => {
                    try {
                        const data = await OverpassService.query(query);
                        // Check if count > 0
                        const count = data?.elements?.length || 0;
                        return [key, count > 0];
                    } catch (error) {
                        console.error(`Error checking ${key}:`, error);
                        return [key, false]; // Default to false on error
                    }
                })
            );

            return Object.fromEntries(results);
        } catch (error) {
            console.error('Error checking package availability:', error);
            // Return default values on error
            return {
                navigation: true,
                rvRestrictions: false,
                trails: true,
                offroad: true,
                camping: true,
                water: true,
            };
        }
    }

    static calculateDownloadSize(bbox: number[]): number {
        // bbox format: [south, west, north, east]
        const [south, west, north, east] = bbox;

        // Calculate area in square degrees
        const latDiff = Math.abs(north - south);
        const lonDiff = Math.abs(east - west);
        const areaInDegrees = latDiff * lonDiff;

        // More realistic tile estimation for zoom 0-14
        // Considering progressive detail levels
        const avgTileSizeKB = 35;
        const tilesPerSquareDegree = 800; // Better granularity
        const tileDataMB = (areaInDegrees * tilesPerSquareDegree * avgTileSizeKB) / 1024;

        // Vector data scales with area
        // Small areas (cities): ~10MB per sq degree
        // Large areas: ~2MB per sq degree (less dense)
        const densityFactor = areaInDegrees < 1 ? 10 : (areaInDegrees < 10 ? 5 : 2);
        const vectorDataMB = areaInDegrees * densityFactor;

        // Total estimated size
        const totalMB = Math.ceil(tileDataMB + vectorDataMB);

        // Minimum 80MB, maximum 3000MB (3GB)
        return Math.max(80, Math.min(3000, totalMB));
    }

    static async getRegionDetails(id: string) {
        // Mock database lookup
        // In a real scenario, this would query PostGIS/Prisma

        const isBrazilSouth = id === '1' || id.includes('Sul');

        const bbox = isBrazilSouth
            ? [-33.7, -57.6, -22.5, -48.0]
            : [36.0, -9.5, 43.8, 3.3];

        return {
            id: id,
            name: isBrazilSouth ? "Brasil - Região Sul" : "Região Exemplo",
            subtitle: isBrazilSouth ? "América do Sul" : "Mundo",
            bbox: bbox,
            center: {
                lat: isBrazilSouth ? -28.0 : 40.4,
                lon: isBrazilSouth ? -52.0 : -3.7
            },
            lastUpdated: "2023-10-01",
            estimatedSizeMb: this.calculateDownloadSize(bbox),
            packages: {
                navigation: true,
                rvRestrictions: true,
                trails: true,
                offroad: true,
                camping: true,
                water: true,
                dumpStations: isBrazilSouth ? false : true
            },
            status: "NOT_DOWNLOADED",
            downloadProgress: 0.0
        };
    }
}
