import { OverpassService } from './overpass.service.js';
import { AppError } from '../utils/errors.js';
export class OfflineService {
    static async prepareDownload(data) {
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
            const overpassData = await OverpassService.query(OverpassService.buildOfflineQuery(bbox));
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
        }
        catch (error) {
            throw new AppError(`Failed to prepare offline area: ${error.message}`, 500);
        }
    }
    static processOverpassData(data) {
        // Basic processing to categorize elements
        const elements = data.elements || [];
        const trails = elements.filter((e) => e.type === 'way' && ['path', 'track', 'footway', 'bridleway'].includes(e.tags?.highway));
        const roads = elements.filter((e) => e.type === 'way' && ['primary', 'secondary', 'tertiary', 'residential', 'unclassified'].includes(e.tags?.highway));
        const pois = elements.filter((e) => (e.tags?.tourism || e.tags?.amenity || e.tags?.natural) && e.type === 'node');
        return {
            trailsCount: trails.length,
            roadsCount: roads.length,
            poisCount: pois.length,
            // In a real scenario with PostGIS, we'd save these and return IDs or lightweight GeoJSON
            // Sending raw OSM JSON to client for now as requested for "Offline Vectors" download
            raw: data // Client will parse and save to SQLite/Hive
        };
    }
    static async getRegionDetails(id) {
        // Mock database lookup
        // In a real scenario, this would query PostGIS/Prisma
        const isBrazilSouth = id === '1' || id.includes('Sul');
        return {
            id: id,
            name: isBrazilSouth ? "Brasil - Região Sul" : "Região Exemplo",
            subtitle: isBrazilSouth ? "América do Sul" : "Mundo",
            bbox: isBrazilSouth ? [-33.7, -57.6, -22.5, -48.0] : [36.0, -9.5, 43.8, 3.3], // South, West, North, East
            center: {
                lat: isBrazilSouth ? -28.0 : 40.4,
                lon: isBrazilSouth ? -52.0 : -3.7
            },
            lastUpdated: "2023-10-01",
            estimatedSizeMb: isBrazilSouth ? 450 : 1200,
            packages: {
                navigation: true,
                rvRestrictions: true,
                trails: true,
                offroad: true,
                camping: true,
                water: true,
                dumpStations: isBrazilSouth ? false : true
            },
            status: "NOT_DOWNLOADED", // Default for now
            downloadProgress: 0.0
        };
    }
}
