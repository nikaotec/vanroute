import 'package:hive/hive.dart';

part 'downloaded_map.g.dart';

@HiveType(typeId: 2)
class DownloadedMap extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String subtitle;

  @HiveField(3)
  double sizeMb;

  @HiveField(4)
  DateTime downloadedAt;

  @HiveField(5)
  String status; // 'downloaded', 'update_available'

  @HiveField(6)
  String? version;

  DownloadedMap({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.sizeMb,
    required this.downloadedAt,
    this.status = 'downloaded',
    this.version,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'subtitle': subtitle,
      'size_mb': sizeMb,
      'downloaded_at': downloadedAt.toIso8601String(),
      'status': status,
      'version': version ?? 'V1',
    };
  }
}
