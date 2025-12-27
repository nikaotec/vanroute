import axios from 'axios';
import { AppError } from '../utils/errors.js';
export class SearchService {
    static NOMINATIM_URL = 'https://nominatim.openstreetmap.org/search';
    static async location(query) {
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
            return response.data.map((item) => ({
                display_name: item.display_name,
                lat: item.lat,
                lon: item.lon,
                boundingbox: item.boundingbox,
                geojson: item.geojson
            }));
        }
        catch (error) {
            console.error('Nominatim API Error:', error.message);
            if (error.response) {
                console.error('Status:', error.response.status);
                console.error('Data:', error.response.data);
            }
            throw new AppError(`Location search failed: ${error.message}`, 500);
        }
    }
}
