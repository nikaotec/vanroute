import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/utils/responsive_size.dart';
import '../services/offline_map_service.dart';

class MapDetailsScreen extends StatefulWidget {
  final String regionId;
  final Map<String, dynamic>? searchData;

  const MapDetailsScreen({super.key, required this.regionId, this.searchData});

  @override
  State<MapDetailsScreen> createState() => _MapDetailsScreenState();
}

class _MapDetailsScreenState extends State<MapDetailsScreen> {
  final OfflineMapService _offlineService = OfflineMapService();
  late Future<Map<String, dynamic>?> _regionFuture;

  @override
  void initState() {
    super.initState();

    // If we have search data, use it directly instead of fetching from backend
    if (widget.searchData != null) {
      _regionFuture = Future.value(
        _buildRegionFromSearchData(widget.searchData!),
      );
    } else {
      _regionFuture = _offlineService.getRegionDetails(widget.regionId);
    }
  }

  Map<String, dynamic> _buildRegionFromSearchData(
    Map<String, dynamic> searchData,
  ) {
    // Nominatim bbox format: [south, north, west, east]
    // Our format: [south, west, north, east]
    final nominatimBbox = searchData['bbox'] as List;
    final bbox = [
      double.parse(nominatimBbox[0].toString()), // south
      double.parse(nominatimBbox[2].toString()), // west
      double.parse(nominatimBbox[1].toString()), // north
      double.parse(nominatimBbox[3].toString()), // east
    ];

    return {
      'id': widget.regionId,
      'name': searchData['name'],
      'subtitle': 'Região Pesquisada',
      'bbox': bbox,
      'center': {
        'lat': double.parse(searchData['lat'].toString()),
        'lon': double.parse(searchData['lon'].toString()),
      },
      'lastUpdated': DateTime.now().toString().substring(0, 10),
      'estimatedSizeMb': _calculateDownloadSize(bbox),
      'packages': searchData['packages'],
      'status': 'NOT_DOWNLOADED',
      'downloadProgress': 0.0,
      'geojson': searchData['geojson'],
    };
  }

  int _calculateDownloadSize(List<double> bbox) {
    // bbox format: [south, west, north, east]
    final latDiff = (bbox[2] - bbox[0]).abs();
    final lonDiff = (bbox[3] - bbox[1]).abs();
    final areaInDegrees = latDiff * lonDiff;

    // More realistic tile estimation for zoom 0-14
    const avgTileSizeKB = 35;
    const tilesPerSquareDegree = 800;
    final tileDataMB =
        (areaInDegrees * tilesPerSquareDegree * avgTileSizeKB) / 1024;

    // Vector data scales with area
    final densityFactor = areaInDegrees < 1 ? 10 : (areaInDegrees < 10 ? 5 : 2);
    final vectorDataMB = areaInDegrees * densityFactor;

    // Total size with min 80MB, max 3000MB
    final totalMB = (tileDataMB + vectorDataMB).ceil();
    return totalMB.clamp(80, 3000);
  }

  String _buildSubtitleWithDate(Map<String, dynamic> region) {
    final subtitle = region['subtitle'] ?? '';
    final lastUpdated = region['lastUpdated'] as String?;

    if (lastUpdated != null && lastUpdated.isNotEmpty) {
      try {
        final date = DateTime.parse(lastUpdated);
        final months = [
          'Jan',
          'Fev',
          'Mar',
          'Abr',
          'Mai',
          'Jun',
          'Jul',
          'Ago',
          'Set',
          'Out',
          'Nov',
          'Dez',
        ];
        final formattedDate = '${months[date.month - 1]} ${date.year}';
        return subtitle.isNotEmpty
            ? '$subtitle • Atualizado em $formattedDate'
            : 'Atualizado em $formattedDate';
      } catch (e) {
        return subtitle;
      }
    }

    return subtitle;
  }

  List<Polygon> _parseGeoJsonPolygons(Map<String, dynamic> geojson) {
    final List<Polygon> polygons = [];

    try {
      final type = geojson['type'];
      final coordinates = geojson['coordinates'];

      if (type == 'Polygon') {
        // Single polygon: coordinates is List of rings
        final outerRing = coordinates[0] as List;
        polygons.add(
          Polygon(
            points: outerRing
                .map(
                  (coord) => LatLng(coord[1].toDouble(), coord[0].toDouble()),
                )
                .toList(),
            color: const Color(0xFF3B82F6).withOpacity(0.2),
            borderColor: const Color(0xFF3B82F6),
            borderStrokeWidth: 2,
          ),
        );
      } else if (type == 'MultiPolygon') {
        // Multiple polygons: coordinates is List of polygons
        for (var polygon in coordinates) {
          final outerRing = polygon[0] as List;
          polygons.add(
            Polygon(
              points: outerRing
                  .map(
                    (coord) => LatLng(coord[1].toDouble(), coord[0].toDouble()),
                  )
                  .toList(),
              color: const Color(0xFF3B82F6).withOpacity(0.2),
              borderColor: const Color(0xFF3B82F6),
              borderStrokeWidth: 2,
            ),
          );
        }
      }
    } catch (e) {
      print('Error parsing GeoJSON: $e');
    }

    return polygons;
  }

  @override
  Widget build(BuildContext context) {
    final responsive = context.responsive;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Detalhes do Mapa',
          style: TextStyle(
            color: Colors.white,
            fontSize: responsive.sp(20),
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _regionFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
            return Center(
              child: Text(
                'Erro ao carregar detalhes.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: responsive.sp(16),
                ),
              ),
            );
          }

          final region = snapshot.data!;
          final sizeMb = region['estimatedSizeMb'] ?? 0;
          final sizeDisplay = sizeMb >= 1024
              ? '${(sizeMb / 1024).toStringAsFixed(1)} GB'
              : '$sizeMb MB';
          final packages = region['packages'] as Map<String, dynamic>?;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _buildMapPreview(responsive, region),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: responsive.wp(5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: responsive.hp(2)),
                          Text(
                            region['name'] ?? 'Região',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: responsive.sp(28),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: responsive.hp(0.5)),
                          Text(
                            _buildSubtitleWithDate(region),
                            style: TextStyle(
                              color: const Color(0xFF94A3B8),
                              fontSize: responsive.sp(14),
                            ),
                          ),
                          SizedBox(height: responsive.hp(3)),
                          _buildStorageCard(responsive, sizeDisplay),
                          SizedBox(height: responsive.hp(4)),
                          Text(
                            'INCLUSO NESTE PACOTE',
                            style: TextStyle(
                              color: const Color(0xFF94A3B8),
                              fontSize: responsive.sp(12),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                          ),
                          SizedBox(height: responsive.hp(2)),

                          if (packages?['navigation'] == true)
                            _buildFeatureItem(
                              icon: Icons.alt_route,
                              title: 'Navegação Completa',
                              subtitle:
                                  'Mapas de estradas detalhados com orientação por voz.',
                              responsive: responsive,
                            ),
                          if (packages?['rvRestrictions'] == true)
                            _buildFeatureItem(
                              icon: Icons.local_shipping,
                              title: 'Restrições para RVs',
                              subtitle:
                                  'Alertas de altura, peso e largura em pontes e túneis.',
                              responsive: responsive,
                            ),
                          if (packages?['trails'] == true)
                            _buildFeatureItem(
                              icon: Icons.hiking,
                              title: 'Trilhas & Hiking',
                              subtitle:
                                  'Rede completa de trilhas topográficas e caminhos.',
                              responsive: responsive,
                            ),
                          if (packages?['camping'] == true)
                            _buildFeatureItem(
                              icon: Icons.cabin,
                              title: 'Campings e Serviços',
                              subtitle:
                                  'Banco de dados offline de locais seguros para pernoite.',
                              responsive: responsive,
                            ),
                          if (packages?['offroad'] == true)
                            _buildFeatureItem(
                              icon: Icons.terrain,
                              title: 'Off-road',
                              subtitle:
                                  'Rotas e trilhas para veículos 4x4 e aventuras off-road.',
                              responsive: responsive,
                            ),
                          if (packages?['water'] == true)
                            _buildFeatureItem(
                              icon: Icons.water_drop,
                              title: 'Pontos de Água',
                              subtitle:
                                  'Fontes de água potável e locais para abastecimento.',
                              responsive: responsive,
                            ),

                          SizedBox(height: responsive.hp(4)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildBottomBar(responsive, sizeDisplay, region, context),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMapPreview(
    ResponsiveSize responsive,
    Map<String, dynamic> region,
  ) {
    return Container(
      height: responsive.hp(30),
      width: double.infinity,
      margin: EdgeInsets.all(responsive.wp(4)),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Actual Map
          Builder(
            builder: (context) {
              final bbox = region['bbox'] as List?;
              final center = region['center'] as Map<String, dynamic>?;
              final lat = center?['lat']?.toDouble() ?? 0.0;
              final lon = center?['lon']?.toDouble() ?? 0.0;

              return FlutterMap(
                options: MapOptions(
                  initialCameraFit: bbox != null && bbox.length == 4
                      ? CameraFit.bounds(
                          bounds: LatLngBounds(
                            LatLng(
                              bbox[0].toDouble(),
                              bbox[1].toDouble(),
                            ), // SW
                            LatLng(
                              bbox[2].toDouble(),
                              bbox[3].toDouble(),
                            ), // NE
                          ),
                          padding: const EdgeInsets.all(20),
                        )
                      : CameraFit.coordinates(
                          coordinates: [LatLng(lat, lon)],
                          padding: const EdgeInsets.all(20),
                        ),
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.vanroute.app',
                  ),
                  // Use GeoJSON if available, otherwise fallback to bbox rectangle
                  if (region['geojson'] != null)
                    PolygonLayer(
                      polygons: _parseGeoJsonPolygons(region['geojson']),
                    )
                  else if (bbox != null && bbox.length == 4)
                    PolygonLayer(
                      polygons: [
                        Polygon(
                          points: [
                            LatLng(bbox[0].toDouble(), bbox[1].toDouble()),
                            LatLng(bbox[2].toDouble(), bbox[1].toDouble()),
                            LatLng(bbox[2].toDouble(), bbox[3].toDouble()),
                            LatLng(bbox[0].toDouble(), bbox[3].toDouble()),
                          ],
                          color: const Color(0xFF3B82F6).withOpacity(0.2),
                          borderColor: const Color(0xFF3B82F6),
                          borderStrokeWidth: 2,
                        ),
                      ],
                    ),
                ],
              );
            },
          ),
          Positioned(
            left: responsive.wp(4),
            bottom: responsive.hp(2),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: responsive.wp(4),
                vertical: responsive.hp(1),
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withOpacity(0.9),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.public, color: Color(0xFF3B82F6), size: 16),
                  SizedBox(width: responsive.wp(2)),
                  Text(
                    'ÁREA SELECIONADA',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: responsive.sp(12),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageCard(ResponsiveSize responsive, String sizeDisplay) {
    return Container(
      padding: EdgeInsets.all(responsive.wp(5)),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF334155), width: 1),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.sd_storage,
                  color: Color(0xFF3B82F6),
                  size: 20,
                ),
              ),
              SizedBox(width: responsive.wp(3)),
              Text(
                'Armazenamento',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: responsive.sp(16),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '$sizeDisplay REQUERIDOS',
                style: TextStyle(
                  color: const Color(0xFF94A3B8),
                  fontSize: responsive.sp(12),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required ResponsiveSize responsive,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: responsive.hp(3)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF3B82F6), size: 24),
          ),
          SizedBox(width: responsive.wp(4)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: responsive.sp(16),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: responsive.hp(0.5)),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: const Color(0xFF94A3B8),
                    fontSize: responsive.sp(14),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(
    ResponsiveSize responsive,
    String sizeDisplay,
    Map<String, dynamic> region,
    BuildContext context,
  ) {
    final status = region['status'] ?? 'NOT_DOWNLOADED';
    final isDownloading = status == 'DOWNLOADING';
    final isDownloaded = status == 'DOWNLOADED';

    String buttonText = 'Baixar Região ($sizeDisplay)';
    IconData buttonIcon = Icons.download;
    Color buttonColor = const Color(0xFF3B82F6);

    if (isDownloading) {
      buttonText = 'Baixando...';
      buttonIcon = Icons.downloading;
    } else if (isDownloaded) {
      buttonText = 'Região Baixada';
      buttonIcon = Icons.check;
      buttonColor = Colors.green;
    }

    return Container(
      padding: EdgeInsets.fromLTRB(
        responsive.wp(5),
        responsive.hp(0),
        responsive.wp(5),
        responsive.hp(4),
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF0F172A),
        border: Border(top: BorderSide(color: Color(0xFF1E293B))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: responsive.hp(1.5)),
          SizedBox(
            width: double.infinity,
            height: responsive.hp(6.5),
            child: ElevatedButton(
              onPressed: isDownloading || isDownloaded
                  ? null
                  : () {
                      Navigator.of(context).pop(
                        true,
                      ); // Return true to initiate download in previous screen
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(buttonIcon, color: Colors.white),
                  SizedBox(width: responsive.wp(2)),
                  Text(
                    buttonText,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: responsive.sp(16),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
