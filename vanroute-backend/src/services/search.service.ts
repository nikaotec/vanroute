import axios from 'axios';
import { AppError } from '../utils/errors.js';

export interface SearchResult {
    display_name: string;
    lat: string;
    lon: string;
    boundingbox: string[];
    geojson?: any;
}

export class SearchService {
    private static NOMINATIM_URL = 'https://nominatim.openstreetmap.org/search';

    static async location(query: string): Promise<SearchResult[]> {
        try {
            // Respect Nominatim Usage Policy (max 1 req/sec)
            await new Promise(resolve => setTimeout(resolve, 1000));

            const response = await axios.get(this.NOMINATIM_URL, {
                params: {
                    q: query,
                    format: 'json',
                    addressdetails: 1,
                    limit: 5,
                    polygon_geojson: 1,
                    'accept-language': 'pt-BR'
                },
                headers: {
                    'User-Agent': 'VanRoute Mobile App/1.0'
                }
            });

            return await Promise.all(response.data.map(async (place: any) => {
                // Parse bbox: [south, north, west, east] from Nominatim
                const nominatimBbox = place.boundingbox;
                const bbox = [
                    parseFloat(nominatimBbox[0]), // south
                    parseFloat(nominatimBbox[2]), // west
                    parseFloat(nominatimBbox[1]), // north
                    parseFloat(nominatimBbox[3])  // east
                ];

                // Import OfflineService to check packages
                const { OfflineService } = await import('./offline.service.js');
                const packages = await OfflineService.checkPackageAvailability(bbox);

                return {
                    display_name: place.display_name,
                    lat: place.lat,
                    lon: place.lon,
                    boundingbox: place.boundingbox,
                    geojson: place.geojson,
                    packages: {
                        ...packages,
                        dumpStations: false
                    }
                };
            }));
        } catch (error: any) {
            console.error('Nominatim API Error:', error.message);
            if (error.response) {
                console.error('Status:', error.response.status);
                console.error('Data:', error.response.data);
            }
            throw new AppError(`Location search failed: ${error.message}`, 500);
        }
    }
}
