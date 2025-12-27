import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import './tile_download_manager.dart';

class OfflineMapService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl:
          'http://192.168.3.197:3000/api', // Updated for physical device access
      connectTimeout: const Duration(seconds: 10),
    ),
  );

  Future<List<dynamic>> searchLocation(String query) async {
    try {
      final response = await _dio.get(
        '/search/location',
        queryParameters: {'q': query},
      );
      return response.data;
    } catch (e) {
      print('Search Error: $e');
      return [];
    }
  }

  Future<String?> prepareRegion(String name, List<double> bbox) async {
    try {
      final response = await _dio.post(
        '/offline/prepare',
        data: {'name': name, 'bbox': bbox},
      );
      return response.data['jobId'];
    } catch (e) {
      print('Prepare Error: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> checkStatus(String jobId) async {
    try {
      final response = await _dio.get('/offline/status/$jobId');
      return response.data;
    } catch (e) {
      print('Status Error: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getRegionDetails(String id) async {
    try {
      final response = await _dio.get('/offline/regions/$id');
      return response.data;
    } catch (e) {
      print('Get Region Details Error: $e');
      return null;
    }
  }

  Future<bool> downloadPackage(String jobId, String fileName) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final filePath = '${directory.path}/offline_maps/$fileName.json';

      // Ensure directory exists
      final dir = Directory('${directory.path}/offline_maps');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      final response = await _dio.get('/offline/download/$jobId');
      final file = File(filePath);
      await file.writeAsString(jsonEncode(response.data));

      return true;
    } catch (e) {
      print('Download Error: $e');
      return false;
    }
  }

  Future<void> downloadRegion(
    Map<String, dynamic> region,
    Function(double progress) onProgress,
  ) async {
    try {
      // 1. Prepare Metadata on Backend
      final response = await _dio.post(
        '/offline/prepare',
        data: {
          'name': region['name'],
          'lat': double.parse(region['lat']),
          'lon': double.parse(region['lon']),
          'preferredRadiusKm': 5, // Default or dynamic
        },
      );

      final data = response.data;
      final bboxRaw = data['area']['bbox']; // [minLon, minLat, maxLon, maxLat]
      final bbox = (bboxRaw as List).map((e) => (e as num).toDouble()).toList();
      final vectors = data['vectors'];
      final tileServer = data['tiles']['tileServer'];
      final minZoom = data['tiles']['minZoom'];
      final maxZoom = data['tiles']['maxZoom'];

      // 2. Save Vectors Locally
      final directory = await getApplicationDocumentsDirectory();
      final vectorFile = File(
        '${directory.path}/offline_maps/vectors_${region['name']}.json',
      );
      if (!await vectorFile.parent.exists()) {
        await vectorFile.parent.create(recursive: true);
      }
      await vectorFile.writeAsString(jsonEncode(vectors));

      // 3. Download Tiles
      final tileManager = TileDownloadManager(
        tileServer: tileServer,
        minZoom: minZoom,
        maxZoom: maxZoom,
        onProgress: (current, total) {
          final percentage = current / total;
          onProgress(percentage);
        },
      );

      await tileManager.downloadTiles(bbox, region['name']);

      onProgress(1.0); // Complete
    } catch (e) {
      print('Download Region Error: $e');
      throw e;
    }
  }

  Future<List<File>> getOfflinePackages() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final dir = Directory('${directory.path}/offline_maps');
      if (!await dir.exists()) return [];

      return dir.listSync().whereType<File>().toList();
    } catch (e) {
      return [];
    }
  }
}
