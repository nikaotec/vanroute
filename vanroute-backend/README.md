# Vanlife Offline Map Backend

Node.js + TypeScript backend for providing offline map data (POIs) to the VanRoute mobile app.

## Features
- **OSM Data Fetching**: Queries Overpass API for camping sites, water stations, dump stations, etc.
- **Spatial Storage**: Uses PostgreSQL + PostGIS for efficient BBOX and location queries.
- **Offline Regions**: Manage map regions with version tracking for delta updates.
- **REST API**: Simple endpoints for mobile app integration.

## Architecture
- **Language**: TypeScript
- **Framework**: Express
- **Database**: PostgreSQL + PostGIS
- **ORM**: Prisma (with raw SQL for spatial ops)

## Getting Started

### 1. Requirements
- Node.js 18+
- Docker & Docker Compose
- PostgreSQL with PostGIS extension

### 2. Environment Setup
Create a `.env` file in the root:
```env
DATABASE_URL="postgresql://user:password@localhost:5432/vanlife?schema=public"
PORT=3000
```

### 3. Database Migration
Enable PostGIS and create tables:
```bash
# Run initial prisma setup
npx prisma generate
# Manual SQL for PostGIS integration (run in psql)
CREATE EXTENSION IF NOT EXISTS postgis;
ALTER TABLE regions ADD COLUMN bbox geometry(Polygon, 4326);
ALTER TABLE pois ADD COLUMN geom geometry(Point, 4326);
CREATE INDEX regions_bbox_idx ON regions USING GIST (bbox);
CREATE INDEX pois_geom_idx ON pois USING GIST (geom);
```

### 4. Running Local
```bash
npm install
npm run dev
```

## API Endpoints

- `GET /api/regions`: List all regions available for offline download.
- `POST /api/regions/:id/prepare`: Fetch latest OSM data for a region via Overpass.
- `GET /api/regions/:id/pois`: Download all POIs for a specific region (optimized for mobile).

## POIs Support
- Tourism: camp_site
- Amenity: drinking_water, sanitary_dump_station, charging_station
- Parking: parking (with overnight allowed)
