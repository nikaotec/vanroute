import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/vehicle_provider.dart';
import '../../../core/utils/responsive_size.dart';
import '../../offline/services/offline_map_service.dart';
import 'dart:convert';

/// Main Map Screen - Primary navigation interface
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  int _selectedBottomNavIndex = 0;

  // Advanced Features State
  bool _isBatterySaver = false;
  StreamSubscription<Position>? _positionStreamSubscription;
  LatLng? _currentPosition;
  bool _followUser = true;

  // Search Panel State
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearchFocused = false;
  final TextEditingController _searchController = TextEditingController();
  List<String> _suggestions = [];
  final List<String> _mockPlaces = [
    'São Paulo, SP',
    'Rio de Janeiro, RJ',
    'Camping Vale das Pedras',
    'Posto Shell - Rod. dos Bandeirantes',
    'Curitiba, PR',
    'Belo Horizonte, MG',
    'Camping do Siri',
  ];

  // Map Layers State
  bool _showVehicleRestrictions = true;
  bool _showGasStations = false;
  bool _showCamping = false;

  // Offline Data
  List<Polyline> _offlineTrails = [];
  List<Marker> _offlinePois = [];
  final OfflineMapService _offlineService = OfflineMapService();
  bool _showOfflineData = true;

  // Mock Restrictions Data (Legacy, will be replaced by SQLite queries)
  // final List<Marker> _mockRestrictions = [];

  @override
  void initState() {
    super.initState();
    _startLocationTracking();
    _loadOfflineData();
    _searchFocusNode.addListener(_onSearchFocusChange);
    _searchController.addListener(_onSearchTextChanged);
  }

  Future<void> _loadOfflineData() async {
    final packages = await _offlineService.getOfflinePackages();
    List<Polyline> trails = [];
    List<Marker> pois = [];

    for (var file in packages) {
      try {
        final content = await file.readAsString();
        final data = jsonDecode(content);

        // Process Trails
        if (data['trails'] != null) {
          for (var trail in data['trails']) {
            final geom = trail['geom'] as String;
            final coords = _parseLineString(geom);
            if (coords.isNotEmpty) {
              trails.add(
                Polyline(
                  points: coords,
                  color: Colors.orange.withOpacity(0.7),
                  strokeWidth: 3,
                ),
              );
            }
          }
        }

        // Process POIs
        if (data['pois'] != null) {
          for (var poi in data['pois']) {
            final geom = poi['geom'] as String;
            final point = _parsePoint(geom);
            if (point != null) {
              pois.add(
                Marker(
                  point: point,
                  width: 30,
                  height: 30,
                  child: Icon(
                    _getPoiIcon(poi['type']),
                    color: Colors.blue,
                    size: 20,
                  ),
                ),
              );
            }
          }
        }
      } catch (e) {
        print('Error loading offline package: $e');
      }
    }

    setState(() {
      _offlineTrails = trails;
      _offlinePois = pois;
    });
  }

  LatLng? _parsePoint(String wkt) {
    try {
      final match = RegExp(r"POINT\(([-\d.]+) ([-\d.]+)\)").firstMatch(wkt);
      if (match != null) {
        return LatLng(
          double.parse(match.group(2)!),
          double.parse(match.group(1)!),
        );
      }
    } catch (e) {}
    return null;
  }

  List<LatLng> _parseLineString(String wkt) {
    try {
      final match = RegExp(r"LINESTRING\((.*)\)").firstMatch(wkt);
      if (match != null) {
        final content = match.group(1)!;
        return content.split(',').map((pair) {
          final parts = pair.trim().split(' ');
          return LatLng(double.parse(parts[1]), double.parse(parts[0]));
        }).toList();
      }
    } catch (e) {}
    return [];
  }

  IconData _getPoiIcon(String type) {
    switch (type) {
      case 'camp_site':
        return Icons.terrain;
      case 'drinking_water':
        return Icons.local_drink;
      case 'spring':
        return Icons.opacity;
      default:
        return Icons.location_on;
    }
  }

  @override
  void dispose() {
    _positionStreamSubscription?.cancel();
    _searchFocusNode.removeListener(_onSearchFocusChange);
    _searchController.removeListener(_onSearchTextChanged);
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchTextChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _suggestions = [];
      } else {
        _suggestions = _mockPlaces
            .where((place) => place.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  void _onSearchFocusChange() {
    setState(() {
      _isSearchFocused = _searchFocusNode.hasFocus;
    });
  }

  Future<void> _startLocationTracking() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    if (permission == LocationPermission.deniedForever) return;

    // Initial position
    final position = await Geolocator.getCurrentPosition();
    setState(() {
      _currentPosition = LatLng(position.latitude, position.longitude);
      _mapController.move(_currentPosition!, 15.0);
    });

    _listenToLocation();
  }

  void _listenToLocation() {
    _positionStreamSubscription?.cancel();

    final locationSettings = _isBatterySaver
        ? const LocationSettings(
            accuracy: LocationAccuracy.low,
            distanceFilter: 50,
          )
        : AndroidSettings(
            accuracy: LocationAccuracy.best,
            distanceFilter: 0,
            intervalDuration: const Duration(seconds: 1),
            foregroundNotificationConfig: const ForegroundNotificationConfig(
              notificationText: "VanRoute está acompanhando sua localização",
              notificationTitle: "Rastreamento Ativo",
              enableWakeLock: true,
            ),
          );

    _positionStreamSubscription =
        Geolocator.getPositionStream(locationSettings: locationSettings).listen(
          (Position position) {
            final newPos = LatLng(position.latitude, position.longitude);
            if (mounted) {
              setState(() {
                _currentPosition = newPos;
                if (_followUser) {
                  _mapController.move(newPos, _mapController.camera.zoom);
                }
              });
            }
          },
          onError: (error) {
            debugPrint('Location stream error: $error');
          },
        );
  }

  void _toggleBatterySaver() {
    setState(() {
      _isBatterySaver = !_isBatterySaver;
      _listenToLocation();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isBatterySaver
              ? 'Modo Economia de Bateria Ativado'
              : 'Modo Economia de Bateria Desativado',
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: _isBatterySaver
            ? AppColors.warning
            : AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vehicleProvider = context.watch<VehicleProvider>();
    final activeVehicle = vehicleProvider.activeVehicle;
    final responsive = context.responsive;

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      endDrawer: _buildLayersDrawer(responsive),
      body: Stack(
        children: [
          // MapLibre Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(-23.5505, -46.6333),
              initialZoom: 13.0,
              onPointerDown: (event, point) {
                if (_followUser) {
                  setState(() {
                    _followUser = false;
                  });
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'avs.com.vanroute',
              ),
              if (_currentPosition != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentPosition!,
                      width: 40,
                      height: 40,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.accentBlue.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: AppColors.accentBlue,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              if (_showOfflineData) ...[
                PolylineLayer(polylines: _offlineTrails),
                MarkerLayer(markers: _offlinePois),
              ],
            ],
          ),

          // Vignette Effect (Shadow Overlay)
          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.0,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.1),
                    Colors.black.withOpacity(0.5),
                  ],
                  stops: const [0.5, 0.75, 1.0],
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withOpacity(0.8),
                  ],
                  stops: const [0.0, 0.2, 0.8, 1.0],
                ),
              ),
            ),
          ),

          // Map Dimming Overlay (when search is focused)
          IgnorePointer(
            ignoring: !_isSearchFocused,
            child: GestureDetector(
              onTap: () => _searchFocusNode.unfocus(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeInOut,
                color: _isSearchFocused
                    ? Colors.black.withOpacity(0.7)
                    : Colors.transparent,
              ),
            ),
          ),

          // Top Bar - Vehicle and Status Chips
          Positioned(
            top: MediaQuery.of(context).padding.top + responsive.hp(1),
            left: responsive.wp(4),
            right: responsive.wp(4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Vehicle Chip
                GestureDetector(
                  onTap: () => context.push('/home/settings/vehicles'),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: responsive.wp(3),
                      vertical: responsive.hp(0.8),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cardDark.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(responsive.hp(3)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.directions_bus_rounded,
                          color: AppColors.accentBlue,
                          size: responsive.sp(20),
                        ),
                        SizedBox(width: responsive.wp(2)),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Veículo',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: responsive.sp(9),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  activeVehicle?.name ?? "Van 3.5t",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: responsive.sp(13),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: AppColors.textSecondary,
                                  size: responsive.sp(14),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Online Status Chip
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: responsive.wp(3.5),
                    vertical: responsive.hp(1),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cardDark.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(responsive.hp(3)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: responsive.sp(8),
                        height: responsive.sp(8),
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: responsive.wp(2)),
                      Text(
                        'Online',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: responsive.sp(13),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Right Side Sidebar Buttons
          Positioned(
            right: responsive.wp(4),
            top: MediaQuery.of(context).padding.top + responsive.hp(12),
            child: Column(
              children: [
                // Layers Button
                Builder(
                  builder: (context) => _buildSidebarButton(
                    icon: Icons.layers_rounded,
                    onPressed: () => Scaffold.of(context).openEndDrawer(),
                    responsive: responsive,
                  ),
                ),
                SizedBox(height: responsive.hp(3)),

                // Offline Download Button (Orange Circular)
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: responsive.wp(14),
                      height: responsive.wp(14),
                      decoration: BoxDecoration(
                        color: AppColors.warning,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.warning.withOpacity(0.3),
                            blurRadius: 15,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => context.push('/home/offline'),
                          customBorder: const CircleBorder(),
                          child: Icon(
                            Icons.file_download_rounded,
                            color: Colors.white,
                            size: responsive.sp(26),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: -responsive.hp(0.5),
                      right: -responsive.wp(1),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: responsive.wp(2),
                          vertical: responsive.hp(0.4),
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          borderRadius: BorderRadius.circular(responsive.hp(1)),
                          border: Border.all(
                            color: AppColors.backgroundDark,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          '2.8m',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: responsive.sp(10),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: responsive.hp(3)),

                // Alerts Button (Design Accurate Yellow)
                _buildSidebarButton(
                  icon: Icons.warning_amber_rounded,
                  onPressed: () {},
                  responsive: responsive,
                  iconColor: AppColors.warning,
                ),
                SizedBox(height: responsive.hp(6)),

                // Zoom Controls (Unified Block)
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardDark.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(responsive.hp(1.5)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      _buildSidebarIconButton(
                        icon: Icons.add_rounded,
                        onPressed: () {
                          _mapController.move(
                            _mapController.camera.center,
                            _mapController.camera.zoom + 1,
                          );
                        },
                        responsive: responsive,
                      ),
                      Container(
                        width: responsive.wp(7),
                        height: 1.5,
                        color: AppColors.divider.withOpacity(0.3),
                      ),
                      _buildSidebarIconButton(
                        icon: Icons.remove_rounded,
                        onPressed: () {
                          _mapController.move(
                            _mapController.camera.center,
                            _mapController.camera.zoom - 1,
                          );
                        },
                        responsive: responsive,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: responsive.hp(2)),

                // Re-center Button (appears when not following)
                if (!_followUser)
                  _buildSidebarButton(
                    icon: Icons.my_location_rounded,
                    onPressed: () {
                      if (_currentPosition != null) {
                        _mapController.move(
                          _currentPosition!,
                          _mapController.camera.zoom,
                        );
                        setState(() {
                          _followUser = true;
                        });
                      }
                    },
                    responsive: responsive,
                    backgroundColor: AppColors.accentBlue.withOpacity(0.9),
                  ),
                if (!_followUser) SizedBox(height: responsive.hp(2)),

                // Battery Saver Toggle
                _buildSidebarButton(
                  icon: _isBatterySaver
                      ? Icons.battery_saver_rounded
                      : Icons.battery_std_rounded,
                  onPressed: _toggleBatterySaver,
                  responsive: responsive,
                  iconColor: _isBatterySaver ? AppColors.warning : Colors.white,
                ),
              ],
            ),
          ),

          // Bottom Panel - Interactive Search (Expandable)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.backgroundDark,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(responsive.hp(4)),
                  topRight: Radius.circular(responsive.hp(4)),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(
                      _isSearchFocused ? 0.6 : 0.3,
                    ),
                    blurRadius: 20,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // HandleBar (subtle)
                  Container(
                    margin: EdgeInsets.only(top: responsive.hp(1.5)),
                    width: responsive.wp(12),
                    height: responsive.hp(0.6),
                    decoration: BoxDecoration(
                      color: AppColors.textTertiary.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),

                  // Search Bar with Real TextField
                  Padding(
                    padding: EdgeInsets.all(responsive.wp(4)),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: responsive.wp(4),
                        vertical: responsive.hp(0.2),
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.cardDark.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(responsive.hp(2)),
                        border: Border.all(
                          color: Colors.transparent,
                          width: 0,
                        ), // Explicitly no border
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search,
                            color: AppColors.accentBlue,
                            size: responsive.sp(22),
                          ),
                          SizedBox(width: responsive.wp(3)),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: responsive.sp(15),
                              ),
                              decoration: InputDecoration(
                                hintText: 'Para onde vamos?',
                                hintStyle: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: responsive.sp(15),
                                ),
                                border: InputBorder.none,
                                focusedBorder:
                                    InputBorder.none, // Disable focus border
                                enabledBorder:
                                    InputBorder.none, // Disable enabled border
                                errorBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                                isDense: true,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.mic_none_rounded,
                            color: AppColors.textSecondary,
                            size: responsive.sp(22),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Collapsible Content (Quick Access or Suggestions)
                  AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: _isSearchFocused ? responsive.hp(40) : 0,
                      ),
                      child: _isSearchFocused
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_searchController.text.isEmpty)
                                  // Quick Access Tabs
                                  Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      responsive.wp(2),
                                      0,
                                      responsive.wp(2),
                                      responsive.hp(3),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceAround,
                                      children: [
                                        _buildQuickTab(
                                          Icons.home_rounded,
                                          'Casa',
                                          responsive,
                                        ),
                                        _buildQuickTab(
                                          Icons.local_gas_station_rounded,
                                          'Postos',
                                          responsive,
                                        ),
                                        _buildQuickTab(
                                          Icons.terrain_rounded,
                                          'Camping',
                                          responsive,
                                        ),
                                        _buildQuickTab(
                                          Icons.people_rounded,
                                          'Comunidade',
                                          responsive,
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  // Suggestion List
                                  Flexible(
                                    child: ListView.separated(
                                      shrinkWrap: true,
                                      physics: const ClampingScrollPhysics(),
                                      itemCount: _suggestions.length,
                                      separatorBuilder: (context, index) =>
                                          Divider(
                                            color: AppColors.divider
                                                .withOpacity(0.1),
                                            indent: responsive.wp(15),
                                          ),
                                      itemBuilder: (context, index) {
                                        return ListTile(
                                          leading: Icon(
                                            Icons.location_on_outlined,
                                            color: AppColors.textSecondary,
                                            size: responsive.sp(20),
                                          ),
                                          title: Text(
                                            _suggestions[index],
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: responsive.sp(14),
                                            ),
                                          ),
                                          onTap: () {
                                            _searchController.text =
                                                _suggestions[index];
                                            _searchFocusNode.unfocus();
                                          },
                                        );
                                      },
                                    ),
                                  ),
                                SizedBox(height: responsive.hp(2)),
                              ],
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),

      // Bottom Navigation
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: AppColors.divider.withOpacity(0.1),
              width: 1,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedBottomNavIndex,
          elevation: 0,
          backgroundColor: AppColors.backgroundDark,
          selectedItemColor: AppColors.accentBlue,
          unselectedItemColor: AppColors.textTertiary,
          selectedLabelStyle: TextStyle(
            fontSize: responsive.sp(11),
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: TextStyle(
            fontSize: responsive.sp(11),
            fontWeight: FontWeight.w500,
          ),
          onTap: (index) {
            setState(() {
              _selectedBottomNavIndex = index;
            });
            switch (index) {
              case 0:
                break;
              case 1:
                break;
              case 2:
                context.push('/home/contribute');
                break;
              case 3:
                context.push('/home/settings');
                break;
            }
          },
          items: const [
            BottomNavigationBarItem(
              icon: Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Icon(Icons.map_rounded),
              ),
              label: 'Mapa',
            ),
            BottomNavigationBarItem(
              icon: Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Icon(Icons.bookmark_outline_rounded),
              ),
              label: 'Salvos',
            ),
            BottomNavigationBarItem(
              icon: Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Icon(Icons.add_circle_outline_rounded),
              ),
              label: 'Contribuir',
            ),
            BottomNavigationBarItem(
              icon: Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Icon(Icons.settings_outlined),
              ),
              label: 'Ajustes',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarButton({
    required IconData icon,
    required VoidCallback onPressed,
    required ResponsiveSize responsive,
    Color? backgroundColor,
    Color? iconColor,
  }) {
    return Container(
      width: responsive.wp(12),
      height: responsive.wp(12),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.cardDark.withOpacity(0.9),
        borderRadius: BorderRadius.circular(responsive.hp(1.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(responsive.hp(1.5)),
          child: Icon(
            icon,
            color: iconColor ?? Colors.white,
            size: responsive.sp(22),
          ),
        ),
      ),
    );
  }

  Widget _buildSidebarIconButton({
    required IconData icon,
    required VoidCallback onPressed,
    required ResponsiveSize responsive,
  }) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, color: Colors.white, size: responsive.sp(22)),
      padding: EdgeInsets.all(responsive.wp(2)),
      constraints: const BoxConstraints(),
    );
  }

  Widget _buildQuickTab(
    IconData icon,
    String label,
    ResponsiveSize responsive,
  ) {
    Color iconBgColor;
    switch (label) {
      case 'Casa':
        iconBgColor = const Color(0xFF1E293B); // Darker blue/grey
        break;
      case 'Postos':
        iconBgColor = const Color(0xFF0F766E); // Dark teal
        break;
      case 'Camping':
        iconBgColor = const Color(0xFFB45309); // Burnt orange
        break;
      case 'Comunidade':
        iconBgColor = const Color(0xFF7E22CE); // Rich purple
        break;
      default:
        iconBgColor = AppColors.cardLight;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: responsive.wp(14),
          height: responsive.wp(14),
          decoration: BoxDecoration(
            color: iconBgColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, size: responsive.sp(22), color: Colors.white),
        ),
        SizedBox(height: responsive.hp(1)),
        Text(
          label,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: responsive.sp(11),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildLayersDrawer(ResponsiveSize responsive) {
    return Drawer(
      backgroundColor: AppColors.backgroundDark,
      width: responsive.wp(75),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.all(responsive.wp(6)),
              child: Row(
                children: [
                  Icon(
                    Icons.layers_rounded,
                    color: AppColors.accentBlue,
                    size: responsive.sp(24),
                  ),
                  SizedBox(width: responsive.wp(3)),
                  Text(
                    'Camadas do Mapa',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: responsive.sp(18),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.divider),
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: responsive.wp(2)),
                children: [
                  _buildLayerTile(
                    icon: Icons.warning_amber_rounded,
                    title: 'Restrições de Veículo',
                    subtitle: 'Altura, peso e zonas restritas',
                    value: _showVehicleRestrictions,
                    onChanged: (val) =>
                        setState(() => _showVehicleRestrictions = val),
                    responsive: responsive,
                    activeColor: AppColors.danger,
                  ),
                  _buildLayerTile(
                    icon: Icons.local_gas_station_rounded,
                    title: 'Postos de Combustível',
                    subtitle: 'Exibir postos no trajeto',
                    value: _showGasStations,
                    onChanged: (val) => setState(() => _showGasStations = val),
                    responsive: responsive,
                  ),
                  _buildLayerTile(
                    icon: Icons.terrain_rounded,
                    title: 'Áreas de Camping',
                    subtitle: 'Wild camping e pontos de apoio',
                    value: _showCamping,
                    onChanged: (val) => setState(() => _showCamping = val),
                    responsive: responsive,
                    activeColor: AppColors.success,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLayerTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required ResponsiveSize responsive,
    Color? activeColor,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.symmetric(
        horizontal: responsive.wp(4),
        vertical: responsive.hp(0.5),
      ),
      leading: Container(
        padding: EdgeInsets.all(responsive.wp(2)),
        decoration: BoxDecoration(
          color: (activeColor ?? AppColors.accentBlue).withOpacity(0.1),
          borderRadius: BorderRadius.circular(responsive.hp(1)),
        ),
        child: Icon(
          icon,
          color: activeColor ?? AppColors.accentBlue,
          size: responsive.sp(20),
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: Colors.white,
          fontSize: responsive.sp(14),
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: AppColors.textSecondary,
          fontSize: responsive.sp(11),
        ),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: activeColor ?? AppColors.accentBlue,
        activeTrackColor: (activeColor ?? AppColors.accentBlue).withOpacity(
          0.3,
        ),
      ),
    );
  }
}
