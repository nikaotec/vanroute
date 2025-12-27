import 'dart:io';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

class TileDownloadManager {
  final Dio _dio = Dio();
  final String _tileServer;
  final int _minZoom;
  final int _maxZoom;
  final Function(int progress, int total)? onProgress;

  TileDownloadManager({
    required String tileServer,
    int minZoom = 10,
    int maxZoom = 16,
    this.onProgress,
  }) : _tileServer = tileServer,
       _minZoom = minZoom,
       _maxZoom = maxZoom;

  Future<void> downloadTiles(List<double> bbox, String regionName) async {
    // bbox: [minLon, minLat, maxLon, maxLat]
    final minLon = bbox[0];
    final minLat = bbox[1];
    final maxLon = bbox[2];
    final maxLat = bbox[3];

    final directory = await getApplicationDocumentsDirectory();
    final tileDir = Directory('${directory.path}/offline_tiles/$regionName');
    if (!await tileDir.exists()) {
      await tileDir.create(recursive: true);
    }

    int totalTiles = 0;
    for (int z = _minZoom; z <= _maxZoom; z++) {
      totalTiles += _countTiles(z, minLat, maxLat, minLon, maxLon);
    }

    int downloaded = 0;

    for (int z = _minZoom; z <= _maxZoom; z++) {
      final minX = _lonToTileX(minLon, z);
      final maxX = _lonToTileX(maxLon, z);
      final minY = _latToTileY(maxLat, z); // Latitude is inverted
      final maxY = _latToTileY(minLat, z);

      for (int x = minX; x <= maxX; x++) {
        for (int y = minY; y <= maxY; y++) {
          final url = _tileServer
              .replaceAll('{z}', z.toString())
              .replaceAll('{x}', x.toString())
              .replaceAll('{y}', y.toString());

          final savePath = '${tileDir.path}/$z/$x/$y.png';
          final file = File(savePath);

          if (!await file.exists()) {
            try {
              if (!await file.parent.exists()) {
                await file.parent.create(recursive: true);
              }
              await _dio.download(url, savePath);
            } catch (e) {
              print('Failed to download tile $z/$x/$y: $e');
            }
          }
          downloaded++;
          onProgress?.call(downloaded, totalTiles);
        }
      }
    }
  }

  int _countTiles(
    int z,
    double minLat,
    double maxLat,
    double minLon,
    double maxLon,
  ) {
    final minX = _lonToTileX(minLon, z);
    final maxX = _lonToTileX(maxLon, z);
    final minY = _latToTileY(maxLat, z);
    final maxY = _latToTileY(minLat, z);
    return (maxX - minX + 1) * (maxY - minY + 1);
  }

  int _lonToTileX(double lon, int z) {
    return ((lon + 180.0) / 360.0 * pow(2.0, z)).floor();
  }

  int _latToTileY(double lat, int z) {
    return ((1.0 -
                log(tan(lat * pi / 180.0) + 1.0 / cos(lat * pi / 180.0)) / pi) /
            2.0 *
            pow(2.0, z))
        .floor();
  }
}
