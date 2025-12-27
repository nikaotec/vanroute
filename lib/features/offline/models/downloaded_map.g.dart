// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'downloaded_map.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class DownloadedMapAdapter extends TypeAdapter<DownloadedMap> {
  @override
  final int typeId = 2;

  @override
  DownloadedMap read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DownloadedMap(
      id: fields[0] as String,
      name: fields[1] as String,
      subtitle: fields[2] as String,
      sizeMb: fields[3] as double,
      downloadedAt: fields[4] as DateTime,
      status: fields[5] as String,
      version: fields[6] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, DownloadedMap obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.subtitle)
      ..writeByte(3)
      ..write(obj.sizeMb)
      ..writeByte(4)
      ..write(obj.downloadedAt)
      ..writeByte(5)
      ..write(obj.status)
      ..writeByte(6)
      ..write(obj.version);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DownloadedMapAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
