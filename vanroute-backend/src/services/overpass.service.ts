import axios from 'axios';
import { AppError } from '../utils/errors.js';

export class OverpassService {
    private static OVERPASS_URL = 'https://overpass-api.de/api/interpreter';
    private static TIMEOUT = 60000; // 60 seconds

    static async query(overpassQuery: string) {
        try {
            const response = await axios.post(
                this.OVERPASS_URL,
                `data=${encodeURIComponent(overpassQuery)}`,
                {
                    timeout: this.TIMEOUT,
                    headers: {
                        'Content-Type': 'application/x-www-form-urlencoded',
                        'Accept': 'application/json',
                    },
                }
            );

            if (!response.data || !response.data.elements) {
                throw new AppError('Invalid response from Overpass API', 502);
            }

            return response.data;
        } catch (error: any) {
            if (error.code === 'ECONNABORTED') {
                throw new AppError('Overpass API timeout', 504);
            }
            console.error('Overpass Error:', error.response?.data || error.message);
            throw new AppError(`Overpass API failure: ${error.message}`, error.response?.status || 500);
        }
    }

    static buildOfflineQuery(bbox: string) {
        // bbox: south,west,north,east
        return `
      [out:json][timeout:300];
      (
        // --- Trails & Roads ---
        way["highway"~"path|track|footway|bridleway|cycleway"](${bbox});
        
        // --- POIs for Vanlife/Hiking ---
        // Camping & Sleeping
        node["tourism"~"camp_site|caravan_site|hostel|hotel|chalet"](${bbox});
        way["tourism"~"camp_site|caravan_site|hostel|hotel|chalet"](${bbox});
        node["amenity"="shelter"](${bbox});

        // Water & Sanitary
        node["amenity"~"drinking_water|water_point|sanitary_dump_station|toilets|showers"](${bbox});
        
        // Parking (focus on overnight/nature)
        node["amenity"="parking"](${bbox});
        way["amenity"="parking"](${bbox});

        // Nature & Views
        node["tourism"~"viewpoint|attraction"](${bbox});
        node["natural"~"peak|water|spring"](${bbox});
        
        // Services
        node["amenity"~"fuel|charging_station"](${bbox});
        node["shop"~"supermarket|convenience"](${bbox});
      );
      out body;
      >;
      out skel qt;
    `;
    }
}
