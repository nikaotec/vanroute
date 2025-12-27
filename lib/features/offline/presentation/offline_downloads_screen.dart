import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:disk_space_plus/disk_space_plus.dart';
import '../../../core/utils/responsive_size.dart';
import '../services/offline_map_service.dart';
import '../repositories/downloaded_maps_repository.dart';
import '../models/downloaded_map.dart';
import './offline_search_delegate.dart';
import './map_details_screen.dart';
import 'dart:async';

enum MapStatus { updated, update_available, downloading }

class OfflineDownloadsScreen extends StatefulWidget {
  const OfflineDownloadsScreen({super.key});

  @override
  State<OfflineDownloadsScreen> createState() => _OfflineDownloadsScreenState();
}

class _OfflineDownloadsScreenState extends State<OfflineDownloadsScreen> {
  // Storage Metrics
  double _totalSpaceGB = 64.0;
  double _freeSpaceGB = 12.0;
  double _usedSpaceGB = 48.0;
  double _totalMapsSizeGB = 2.5;

  final OfflineMapService _offlineService = OfflineMapService();
  final DownloadedMapsRepository _repository = DownloadedMapsRepository();
  Timer? _statusTimer;
  Map<String, String> _activeJobs = {}; // jobId -> name

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _searchQuery = '';
  bool _showResults = false;

  List<Map<String, dynamic>> _downloadedRegions = [];
  List<Map<String, dynamic>> _suggestedRegions = [];
  List<Map<String, dynamic>> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _fetchStorageInfo();
    _loadRegions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _statusTimer?.cancel();
    super.dispose();
  }

  bool _isSearchingLoading = false;

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) return;

    setState(() {
      _isSearchingLoading = true;
      _showResults = true;
    });

    try {
      final results = await _offlineService.searchLocation(query);

      if (mounted) {
        setState(() {
          _searchResults = results
              .map(
                (r) => {
                  'id': 'search_${r['display_name'].hashCode}',
                  'name': r['display_name'],
                  'boundingbox': r['boundingbox'],
                  'lat': r['lat'],
                  'lon': r['lon'],
                  'geojson': r['geojson'],
                  'packages': r['packages'],
                  // Search results don't have size yet
                  'size_mb': null,
                },
              )
              .toList();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro na busca: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSearchingLoading = false;
        });
      }
    }
  }

  Future<void> _initiateDownload(
    String name,
    Map<String, dynamic> regionRaw,
  ) async {
    try {
      if (mounted) {
        setState(() {
          _activeJobs[name] = 'Preparing...';
          // Mock adding to list if not there
          final exists = _downloadedRegions.any((r) => r['name'] == name);
          if (!exists) {
            _downloadedRegions.add({
              'id': 'job_${DateTime.now().millisecondsSinceEpoch}',
              'name': name,
              'size_mb': 0, // dynamic
              'status': 'downloading',
              'progress': 0.0,
            });
          }
        });
      }

      // Construct region map expected by downloadRegion
      // Ideally we should have a model, but using map for now
      final regionData = {
        'name': name,
        'lat': regionRaw['lat'],
        'lon': regionRaw['lon'],
      };

      await _offlineService.downloadRegion(regionData, (progress) {
        if (mounted) {
          setState(() {
            final index = _downloadedRegions.indexWhere(
              (r) => r['name'] == name,
            );
            if (index != -1) {
              _downloadedRegions[index]['progress'] = progress;
              _downloadedRegions[index]['status'] = 'downloading';
            }
          });
        }
      });

      if (mounted) {
        // Save to Hive
        final downloadedMap = DownloadedMap(
          id: regionData['name'].hashCode.toString(),
          name: name,
          subtitle: 'Offline',
          sizeMb: 0,
          downloadedAt: DateTime.now(),
          status: 'downloaded',
          version: 'V1',
        );
        await _repository.saveDownloadedMap(downloadedMap);

        // Reload from Hive
        await _loadRegions();

        setState(() {
          _activeJobs.remove(name);
        });

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Download de $name concluído!')));
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _activeJobs.remove(name);
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao baixar $name: $e')));
      }
    }
  }

  // Keeping this for the "Explorar no Mapa" feature if needed,
  // but the user requested search in the list.
  Future<void> _handleSearch() async {
    final result = await showSearch(
      context: context,
      delegate: OfflineSearchDelegate(),
    );

    if (result != null) {
      await _initiateDownload(result['display_name'], result);
    }
  }

  Future<void> _loadRegions() async {
    // Load downloaded maps from Hive
    final downloadedMaps = await _repository.getAllDownloadedMaps();

    setState(() {
      _downloadedRegions = downloadedMaps
          .map(
            (map) => {
              'id': map.id,
              'name': map.name,
              'size_mb': map.sizeMb,
              'version': map.version ?? 'V1',
              'status': map.status,
            },
          )
          .toList();

      // Keep suggested regions as mock for now
      _suggestedRegions = [
        {
          'id': '4',
          'name': 'Uruguai - Costa',
          'size_mb': 98,
          'subtitle': 'Dados para RVs',
        },
        {'id': '5', 'name': 'Paraguai - Assunção', 'size_mb': 64},
      ];
    });
  }

  Future<void> _fetchStorageInfo() async {
    try {
      final diskSpacePlus = DiskSpacePlus();
      final total = await diskSpacePlus.getTotalDiskSpace;
      final free = await diskSpacePlus.getFreeDiskSpace;

      if (mounted && total != null && free != null && total > 0) {
        setState(() {
          _totalSpaceGB = total / 1024;
          _freeSpaceGB = free / 1024;
          _usedSpaceGB = (_totalSpaceGB - _freeSpaceGB).clamp(0, _totalSpaceGB);
        });
      }
    } catch (e) {
      // Keep defaults for demo
    }
  }

  @override
  Widget build(BuildContext context) {
    final responsive = context.responsive;
    final isSearching = _showResults && _searchQuery.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(responsive),
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: responsive.wp(4)),
                children: [
                  _buildStorageCard(responsive),
                  SizedBox(height: responsive.hp(2)),
                  _buildSearchBar(responsive),
                  SizedBox(height: responsive.hp(3)),

                  if (isSearching) ...[
                    _buildSectionHeader(
                      'RESULTADOS DA BUSCA',
                      '${_searchResults.length} encontrados',
                      responsive,
                      isSearchHeader: true,
                    ),
                    SizedBox(height: responsive.hp(2)),
                    ..._searchResults.map(
                      (region) => Padding(
                        padding: EdgeInsets.only(bottom: responsive.hp(1.5)),
                        child: _buildSearchResultItem(region, responsive),
                      ),
                    ),
                  ] else ...[
                    GestureDetector(
                      onTap: _handleSearch,
                      child: _buildExplorarNoMapaCard(responsive),
                    ),
                  ],

                  SizedBox(height: responsive.hp(4)),
                  _buildSectionHeader('Meus Mapas', 'Gerenciar', responsive),
                  SizedBox(height: responsive.hp(2)),
                  ..._downloadedRegions.map(
                    (region) => Padding(
                      padding: EdgeInsets.only(bottom: responsive.hp(1.5)),
                      child: _buildMapItem(region, responsive),
                    ),
                  ),

                  if (!isSearching) ...[
                    SizedBox(height: responsive.hp(4)),
                    _buildSectionHeader('Sugestões Próximas', null, responsive),
                    SizedBox(height: responsive.hp(2)),
                    ..._suggestedRegions.map(
                      (region) => Padding(
                        padding: EdgeInsets.only(bottom: responsive.hp(1.5)),
                        child: _buildSuggestionItem(region, responsive),
                      ),
                    ),
                  ],
                  SizedBox(height: responsive.hp(4)),
                ],
              ),
            ),
            _buildBottomButton(responsive),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ResponsiveSize responsive) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        responsive.wp(2),
        responsive.hp(1),
        responsive.wp(4),
        responsive.hp(1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
          ),
          Text(
            'Mapas Offline',
            style: TextStyle(
              color: Colors.white,
              fontSize: responsive.sp(20),
              fontWeight: FontWeight.w700,
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.settings, color: Colors.white, size: 28),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageCard(ResponsiveSize responsive) {
    return Container(
      padding: EdgeInsets.all(responsive.wp(5)),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ARMAZENAMENTO INTERNO',
            style: TextStyle(
              color: const Color(0xFF94A3B8),
              fontSize: responsive.sp(12),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          SizedBox(height: responsive.hp(1.5)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${_usedSpaceGB.toInt()} GB usados',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: responsive.sp(18),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      'de ${_totalSpaceGB.toInt()} GB',
                      style: TextStyle(
                        color: const Color(0xFF94A3B8),
                        fontSize: responsive.sp(14),
                      ),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${_freeSpaceGB.toInt()} GB Livres',
                  style: TextStyle(
                    color: const Color(0xFF3B82F6),
                    fontSize: responsive.sp(12),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: responsive.hp(2)),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  // Other Apps / System (Used - Maps)
                  Expanded(
                    flex:
                        ((_usedSpaceGB - _totalMapsSizeGB) *
                                100 /
                                _totalSpaceGB)
                            .round(),
                    child: Container(color: const Color(0xFF475569)),
                  ),
                  // Maps (Specific)
                  Expanded(
                    flex: (_totalMapsSizeGB * 100 / _totalSpaceGB).round(),
                    child: Container(color: const Color(0xFF3B82F6)),
                  ),
                  // Free Space
                  Expanded(
                    flex: (_freeSpaceGB * 100 / _totalSpaceGB).round(),
                    child: Container(color: const Color(0xFF0F172A)),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: responsive.hp(2)),
          Row(
            children: [
              _buildLegendItem(
                const Color(0xFF3B82F6),
                'Mapas: ${_totalMapsSizeGB} GB',
                responsive,
              ),
              const Spacer(),
              _buildLegendItem(const Color(0xFF94A3B8), 'Outros', responsive),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(
    Color color,
    String label,
    ResponsiveSize responsive,
  ) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF94A3B8),
            fontSize: responsive.sp(12),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar(ResponsiveSize responsive) {
    return GestureDetector(
      onTap: () => _searchFocusNode.requestFocus(),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: responsive.wp(4)),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(12),
        ),
        child: TextField(
          controller: _searchController,
          focusNode: _searchFocusNode,
          onChanged: (v) => setState(() {
            _searchQuery = v;
            if (v.isEmpty) _showResults = false;
          }),
          textInputAction: TextInputAction.search,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            prefixIcon: IconButton(
              icon: _isSearchingLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF94A3B8),
                      ),
                    )
                  : const Icon(Icons.search, color: Color(0xFF94A3B8)),
              onPressed: () {
                if (_searchController.text.isNotEmpty) {
                  _performSearch(_searchController.text);
                  _searchFocusNode.unfocus();
                } else {
                  _searchFocusNode.requestFocus();
                }
              },
            ),
            hintText: 'Buscar país, estado ou região...',
            hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
            border: InputBorder.none,
            focusedBorder: InputBorder.none,
            enabledBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: responsive.hp(1.8)),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: Color(0xFF94A3B8),
                      size: 20,
                    ),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                        _showResults = false;
                      });
                      _searchFocusNode.requestFocus();
                    },
                  )
                : null,
          ),
          onSubmitted: (v) {
            if (v.isNotEmpty) {
              _performSearch(v);
            }
          },
        ),
      ),
    );
  }

  Widget _buildExplorarNoMapaCard(ResponsiveSize responsive) {
    return Container(
      height: responsive.hp(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        image: const DecorationImage(
          image: AssetImage('assets/images/offline_map_explorer.webp'),
          fit: BoxFit.cover,
        ),
      ),
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.black.withOpacity(0.8), Colors.transparent],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        'Explorar no Mapa',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: responsive.sp(22),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Selecione regiões visualmente',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: responsive.sp(14),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B82F6),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF3B82F6).withOpacity(0.4),
                        blurRadius: 15,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.map, color: Colors.white, size: 28),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    String? action,
    ResponsiveSize responsive, {
    bool isSearchHeader = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            color: isSearchHeader ? const Color(0xFF3B82F6) : Colors.white,
            fontSize: isSearchHeader ? responsive.sp(16) : responsive.sp(22),
            fontWeight: FontWeight.w800,
            letterSpacing: isSearchHeader ? 0.5 : 0,
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: () {},
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            child: Text(
              action,
              style: TextStyle(
                color: const Color(0xFF3B82F6),
                fontSize: responsive.sp(14),
                fontWeight: isSearchHeader ? FontWeight.w500 : FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMapItem(Map<String, dynamic> region, ResponsiveSize responsive) {
    final status = _getMapStatus(region['status']);
    final bool isUpdateAvailable = status == MapStatus.update_available;
    final bool isDownloading = status == MapStatus.downloading;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: isUpdateAvailable
            ? const Border(left: BorderSide(color: Color(0xFFF97316), width: 4))
            : null,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                _buildStatusIcon(status),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        region['name'],
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: responsive.sp(15),
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isDownloading
                            ? 'Baixando... ${(region['progress'] * 100).toInt()}% • ${region['size_mb']} MB'
                            : '${region['size_mb']} MB • ${region['version']}',
                        style: TextStyle(
                          color: isUpdateAvailable
                              ? const Color(0xFFF97316)
                              : const Color(0xFF94A3B8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (isUpdateAvailable) ...[
                  ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(
                        0xFF3B82F6,
                      ).withOpacity(0.15),
                      foregroundColor: const Color(0xFF3B82F6),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      minimumSize: const Size(80, 36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.refresh, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Atualizar',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: responsive.sp(12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (isDownloading) ...[
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(
                      Icons.close,
                      color: Color(0xFF94A3B8),
                      size: 20,
                    ),
                    onPressed: () {},
                  ),
                ] else ...[
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(
                      Icons.more_vert,
                      color: Color(0xFF94A3B8),
                      size: 20,
                    ),
                    onPressed: () {},
                  ),
                ],
              ],
            ),
          ),
          if (isDownloading)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: region['progress'],
                  backgroundColor: const Color(0xFF0F172A),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF3B82F6),
                  ),
                  minHeight: 6,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchResultItem(
    Map<String, dynamic> region,
    ResponsiveSize responsive,
  ) {
    return GestureDetector(
      onTap: () async {
        final regionId =
            region['id']?.toString() ?? 'search_${region['name'].hashCode}';

        // For search results, pass the search data directly
        final Map<String, dynamic>? searchData = region['boundingbox'] != null
            ? {
                'name': region['name'],
                'bbox': region['boundingbox'],
                'lat': region['lat'],
                'lon': region['lon'],
                'geojson': region['geojson'],
                'packages': region['packages'],
              }
            : null;

        final shouldDownload = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                MapDetailsScreen(regionId: regionId, searchData: searchData),
          ),
        );

        if (shouldDownload == true && region['boundingbox'] != null) {
          _initiateDownload(region['name'], region);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFF0F172A),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.public,
                color: Color(0xFF94A3B8),
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    region['name'],
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: responsive.sp(15),
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    region['size_mb'] != null
                        ? '${region['size_mb']} MB'
                        : 'Tamanho a calcular...',
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () {
                if (region['boundingbox'] != null) {
                  _initiateDownload(region['name'], region);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                minimumSize: const Size(80, 40),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.file_download_outlined, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    'Baixar',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: responsive.sp(13),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusIcon(MapStatus status) {
    switch (status) {
      case MapStatus.updated:
        return Container(
          padding: const EdgeInsets.all(6),
          decoration: const BoxDecoration(
            color: Color(0xFF064E3B),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check, color: Color(0xFF10B981), size: 16),
        );
      case MapStatus.update_available:
        return Container(
          padding: const EdgeInsets.all(6),
          decoration: const BoxDecoration(
            color: Color(0xFF451A03),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.warning_amber_rounded,
            color: Color(0xFFF97316),
            size: 16,
          ),
        );
      case MapStatus.downloading:
        return Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFF3B82F6).withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.downloading,
            color: Color(0xFF3B82F6),
            size: 16,
          ),
        );
    }
  }

  Widget _buildSuggestionItem(
    Map<String, dynamic> region,
    ResponsiveSize responsive,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Color(0xFF0F172A),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.public, color: Color(0xFF94A3B8), size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  region['name'],
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: responsive.sp(16),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${region['size_mb']} MB${region['subtitle'] != null ? ' • ${region['subtitle']}' : ''}',
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.file_download_outlined,
            color: Color(0xFF94A3B8),
            size: 28,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton(ResponsiveSize responsive) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          color: const Color(0xFF3B82F6),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF3B82F6).withOpacity(0.4),
              blurRadius: 15,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {},
            borderRadius: BorderRadius.circular(16),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.file_download, color: Colors.white),
                SizedBox(width: 12),
                Text(
                  'Atualizar Todos (1)',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  MapStatus _getMapStatus(String status) {
    if (status == 'update_available') return MapStatus.update_available;
    if (status == 'downloading') return MapStatus.downloading;
    return MapStatus.updated;
  }
}
