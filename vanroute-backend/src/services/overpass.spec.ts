import { OverpassService } from './overpass.service.js';

describe('OverpassService', () => {
    it('should build a valid Vanlife query for a given BBOX', () => {
        const bbox = '-23.7,-46.8,-23.4,-46.4';
        const query = OverpassService.buildVanlifeQuery(bbox);

        expect(query).toContain('tourism"="camp_site"');
        expect(query).toContain('amenity"="drinking_water"');
        expect(query).toContain(bbox);
    });
});
