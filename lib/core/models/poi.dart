import 'package:latlong2/latlong.dart';

/// Point of Interest types
enum POIType {
  camping,
  trail,
  water,
  electricity,
  dumpStation,
  parking,
  fuelStation,
  restArea,
  other,
}

/// POI cost type
enum CostType { free, paid, unknown }

/// Point of Interest model
class PointOfInterest {
  final String id;
  final String name;
  final POIType type;
  final LatLng location;
  final String? description;
  final CostType costType;
  final double? pricePerNight;
  final List<String> amenities;
  final double? maxHeight;
  final double? maxWidth;
  final double? maxLength;
  final double? maxWeight;
  final double rating;
  final int reviewCount;
  final List<String> photoUrls;
  final String? address;
  final bool isVerified;
  final DateTime? lastUpdated;
  final String? contributorId;

  PointOfInterest({
    required this.id,
    required this.name,
    required this.type,
    required this.location,
    this.description,
    this.costType = CostType.unknown,
    this.pricePerNight,
    this.amenities = const [],
    this.maxHeight,
    this.maxWidth,
    this.maxLength,
    this.maxWeight,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.photoUrls = const [],
    this.address,
    this.isVerified = false,
    this.lastUpdated,
    this.contributorId,
  });

  /// Get POI type display name in Portuguese
  String get typeDisplayName {
    switch (type) {
      case POIType.camping:
        return 'Camping';
      case POIType.trail:
        return 'Trilha';
      case POIType.water:
        return 'Água';
      case POIType.electricity:
        return 'Eletricidade';
      case POIType.dumpStation:
        return 'Dump Station';
      case POIType.parking:
        return 'Estacionamento';
      case POIType.fuelStation:
        return 'Posto';
      case POIType.restArea:
        return 'Área de Descanso';
      case POIType.other:
        return 'Outro';
    }
  }

  /// Get cost display string
  String get costDisplay {
    switch (costType) {
      case CostType.free:
        return 'Gratuito';
      case CostType.paid:
        return pricePerNight != null
            ? 'R\$ ${pricePerNight!.toStringAsFixed(2)}/noite'
            : 'Pago';
      case CostType.unknown:
        return 'Não informado';
    }
  }

  /// Check if POI has specific amenity
  bool hasAmenity(String amenity) {
    return amenities.contains(amenity);
  }

  /// Check if vehicle is compatible with this POI
  bool isCompatibleWithVehicle({
    required double vehicleHeight,
    required double vehicleWidth,
    required double vehicleLength,
    required double vehicleWeight,
    double safetyMargin = 0.2,
  }) {
    if (maxHeight != null && vehicleHeight + safetyMargin > maxHeight!) {
      return false;
    }
    if (maxWidth != null && vehicleWidth + safetyMargin > maxWidth!) {
      return false;
    }
    if (maxLength != null && vehicleLength + safetyMargin > maxLength!) {
      return false;
    }
    if (maxWeight != null && vehicleWeight > maxWeight!) {
      return false;
    }
    return true;
  }

  /// Get compatibility warning message
  String? getCompatibilityWarning({
    required double vehicleHeight,
    required double vehicleWidth,
    required double vehicleLength,
    required double vehicleWeight,
  }) {
    if (maxHeight != null && vehicleHeight > maxHeight!) {
      return 'Altura máxima: ${maxHeight!.toStringAsFixed(2)}m - Seu veículo: ${vehicleHeight.toStringAsFixed(2)}m';
    }
    if (maxWidth != null && vehicleWidth > maxWidth!) {
      return 'Largura máxima: ${maxWidth!.toStringAsFixed(2)}m - Seu veículo: ${vehicleWidth.toStringAsFixed(2)}m';
    }
    if (maxLength != null && vehicleLength > maxLength!) {
      return 'Comprimento máximo: ${maxLength!.toStringAsFixed(2)}m - Seu veículo: ${vehicleLength.toStringAsFixed(2)}m';
    }
    if (maxWeight != null && vehicleWeight > maxWeight!) {
      return 'Peso máximo: ${maxWeight!.toStringAsFixed(0)}kg - Seu veículo: ${vehicleWeight.toStringAsFixed(0)}kg';
    }
    return null;
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type.toString(),
      'location': {
        'latitude': location.latitude,
        'longitude': location.longitude,
      },
      'description': description,
      'costType': costType.toString(),
      'pricePerNight': pricePerNight,
      'amenities': amenities,
      'maxHeight': maxHeight,
      'maxWidth': maxWidth,
      'maxLength': maxLength,
      'maxWeight': maxWeight,
      'rating': rating,
      'reviewCount': reviewCount,
      'photoUrls': photoUrls,
      'address': address,
      'isVerified': isVerified,
      'lastUpdated': lastUpdated?.toIso8601String(),
      'contributorId': contributorId,
    };
  }

  /// Create from JSON
  factory PointOfInterest.fromJson(Map<String, dynamic> json) {
    return PointOfInterest(
      id: json['id'] as String,
      name: json['name'] as String,
      type: POIType.values.firstWhere(
        (e) => e.toString() == json['type'],
        orElse: () => POIType.other,
      ),
      location: LatLng(
        (json['location']['latitude'] as num).toDouble(),
        (json['location']['longitude'] as num).toDouble(),
      ),
      description: json['description'] as String?,
      costType: json['costType'] != null
          ? CostType.values.firstWhere(
              (e) => e.toString() == json['costType'],
              orElse: () => CostType.unknown,
            )
          : CostType.unknown,
      pricePerNight: json['pricePerNight'] != null
          ? (json['pricePerNight'] as num).toDouble()
          : null,
      amenities:
          (json['amenities'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      maxHeight: json['maxHeight'] != null
          ? (json['maxHeight'] as num).toDouble()
          : null,
      maxWidth: json['maxWidth'] != null
          ? (json['maxWidth'] as num).toDouble()
          : null,
      maxLength: json['maxLength'] != null
          ? (json['maxLength'] as num).toDouble()
          : null,
      maxWeight: json['maxWeight'] != null
          ? (json['maxWeight'] as num).toDouble()
          : null,
      rating: json['rating'] != null ? (json['rating'] as num).toDouble() : 0.0,
      reviewCount: json['reviewCount'] as int? ?? 0,
      photoUrls:
          (json['photoUrls'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      address: json['address'] as String?,
      isVerified: json['isVerified'] as bool? ?? false,
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.parse(json['lastUpdated'] as String)
          : null,
      contributorId: json['contributorId'] as String?,
    );
  }

  /// Create from OSM data
  factory PointOfInterest.fromOSM(Map<String, dynamic> osmData) {
    // Parse OSM tags to determine POI type and amenities
    final tags = osmData['tags'] as Map<String, dynamic>? ?? {};

    POIType type = POIType.other;
    List<String> amenities = [];

    // Determine type from OSM tags
    if (tags['tourism'] == 'camp_site' || tags['tourism'] == 'caravan_site') {
      type = POIType.camping;
    } else if (tags['amenity'] == 'fuel') {
      type = POIType.fuelStation;
    } else if (tags['amenity'] == 'parking') {
      type = POIType.parking;
    } else if (tags['highway'] == 'rest_area') {
      type = POIType.restArea;
    }

    // Extract amenities
    if (tags['drinking_water'] == 'yes') amenities.add('water');
    if (tags['electricity'] == 'yes') amenities.add('electricity');
    if (tags['toilets'] == 'yes') amenities.add('toilets');
    if (tags['shower'] == 'yes') amenities.add('shower');
    if (tags['wifi'] == 'yes') amenities.add('wifi');
    if (tags['sanitary_dump_station'] == 'yes') amenities.add('dump');

    return PointOfInterest(
      id: osmData['id'].toString(),
      name: tags['name'] as String? ?? 'Unnamed',
      type: type,
      location: LatLng(
        (osmData['lat'] as num).toDouble(),
        (osmData['lon'] as num).toDouble(),
      ),
      description: tags['description'] as String?,
      amenities: amenities,
      address: tags['addr:full'] as String?,
    );
  }
}
