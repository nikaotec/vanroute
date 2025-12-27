import 'package:hive_flutter/hive_flutter.dart';
import '../models/downloaded_map.dart';

class DownloadedMapsRepository {
  static const String _boxName = 'downloaded_maps';
  Box<DownloadedMap>? _box;

  Future<void> init() async {
    if (!Hive.isBoxOpen(_boxName)) {
      _box = await Hive.openBox<DownloadedMap>(_boxName);
    } else {
      _box = Hive.box<DownloadedMap>(_boxName);
    }
  }

  Future<void> saveDownloadedMap(DownloadedMap map) async {
    await init();
    await _box?.put(map.id, map);
  }

  Future<List<DownloadedMap>> getAllDownloadedMaps() async {
    await init();
    return _box?.values.toList() ?? [];
  }

  Future<DownloadedMap?> getDownloadedMap(String id) async {
    await init();
    return _box?.get(id);
  }

  Future<void> deleteDownloadedMap(String id) async {
    await init();
    await _box?.delete(id);
  }

  Future<bool> isMapDownloaded(String id) async {
    await init();
    return _box?.containsKey(id) ?? false;
  }

  Future<void> updateMapStatus(String id, String status) async {
    await init();
    final map = _box?.get(id);
    if (map != null) {
      map.status = status;
      await map.save();
    }
  }
}
