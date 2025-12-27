import 'package:hive/hive.dart';

part 'vehicle.g.dart';

/// Vehicle types supported by VanRoute
enum VehicleType { van, motorhome, trailer }

/// Unit system for measurements
enum UnitSystem { metric, imperial }

/// Vehicle model with all dimensions and specifications
@HiveType(typeId: 0)
class Vehicle extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  VehicleType type;

  @HiveField(3)
  double height; // in meters

  @HiveField(4)
  double width; // in meters

  @HiveField(5)
  double length; // in meters

  @HiveField(6)
  double weight; // in kg

  @HiveField(7)
  int numberOfAxles;

  @HiveField(8)
  bool hasTrailer;

  @HiveField(9)
  double? trailerLength; // in meters, optional

  @HiveField(10)
  bool isDefault;

  @HiveField(11)
  DateTime createdAt;

  @HiveField(12)
  DateTime updatedAt;

  Vehicle({
    required this.id,
    required this.name,
    required this.type,
    required this.height,
    required this.width,
    required this.length,
    required this.weight,
    required this.numberOfAxles,
    this.hasTrailer = false,
    this.trailerLength,
    this.isDefault = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  /// Total length including trailer
  double get totalLength =>
      length + (hasTrailer && trailerLength != null ? trailerLength! : 0);

  /// Get height in feet
  double get heightInFeet => height * 3.28084;

  /// Get width in feet
  double get widthInFeet => width * 3.28084;

  /// Get length in feet
  double get lengthInFeet => length * 3.28084;

  /// Get weight in pounds
  double get weightInPounds => weight * 2.20462;

  /// Get formatted height based on unit system
  String getFormattedHeight(UnitSystem unit) {
    if (unit == UnitSystem.metric) {
      return '${height.toStringAsFixed(2)}m';
    } else {
      return '${heightInFeet.toStringAsFixed(2)}ft';
    }
  }

  /// Get formatted width based on unit system
  String getFormattedWidth(UnitSystem unit) {
    if (unit == UnitSystem.metric) {
      return '${width.toStringAsFixed(2)}m';
    } else {
      return '${widthInFeet.toStringAsFixed(2)}ft';
    }
  }

  /// Get formatted length based on unit system
  String getFormattedLength(UnitSystem unit) {
    if (unit == UnitSystem.metric) {
      return '${totalLength.toStringAsFixed(2)}m';
    } else {
      return '${(totalLength * 3.28084).toStringAsFixed(2)}ft';
    }
  }

  /// Get formatted weight based on unit system
  String getFormattedWeight(UnitSystem unit) {
    if (unit == UnitSystem.metric) {
      return '${weight.toStringAsFixed(0)}kg';
    } else {
      return '${weightInPounds.toStringAsFixed(0)}lbs';
    }
  }

  /// Get vehicle type display name
  String get typeDisplayName {
    switch (type) {
      case VehicleType.van:
        return 'Van';
      case VehicleType.motorhome:
        return 'Motorhome';
      case VehicleType.trailer:
        return 'Trailer';
    }
  }

  /// Check if vehicle can pass through a restriction
  bool canPassHeight(double restrictionHeight, {double safetyMargin = 0.2}) {
    return height + safetyMargin <= restrictionHeight;
  }

  /// Check if vehicle can fit through width restriction
  bool canPassWidth(double restrictionWidth, {double safetyMargin = 0.1}) {
    return width + safetyMargin <= restrictionWidth;
  }

  /// Check if vehicle can fit in length restriction
  bool canPassLength(double restrictionLength, {double safetyMargin = 0.5}) {
    return totalLength + safetyMargin <= restrictionLength;
  }

  /// Check if vehicle is within weight limit
  bool canPassWeight(double weightLimit) {
    return weight <= weightLimit;
  }

  /// Copy with method
  Vehicle copyWith({
    String? id,
    String? name,
    VehicleType? type,
    double? height,
    double? width,
    double? length,
    double? weight,
    int? numberOfAxles,
    bool? hasTrailer,
    double? trailerLength,
    bool? isDefault,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Vehicle(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      height: height ?? this.height,
      width: width ?? this.width,
      length: length ?? this.length,
      weight: weight ?? this.weight,
      numberOfAxles: numberOfAxles ?? this.numberOfAxles,
      hasTrailer: hasTrailer ?? this.hasTrailer,
      trailerLength: trailerLength ?? this.trailerLength,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type.toString(),
      'height': height,
      'width': width,
      'length': length,
      'weight': weight,
      'numberOfAxles': numberOfAxles,
      'hasTrailer': hasTrailer,
      'trailerLength': trailerLength,
      'isDefault': isDefault,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Create from JSON
  factory Vehicle.fromJson(Map<String, dynamic> json) {
    return Vehicle(
      id: json['id'] as String,
      name: json['name'] as String,
      type: VehicleType.values.firstWhere((e) => e.toString() == json['type']),
      height: (json['height'] as num).toDouble(),
      width: (json['width'] as num).toDouble(),
      length: (json['length'] as num).toDouble(),
      weight: (json['weight'] as num).toDouble(),
      numberOfAxles: json['numberOfAxles'] as int,
      hasTrailer: json['hasTrailer'] as bool,
      trailerLength: json['trailerLength'] != null
          ? (json['trailerLength'] as num).toDouble()
          : null,
      isDefault: json['isDefault'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
