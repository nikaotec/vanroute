import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/vehicle.dart';

/// Vehicle Provider - Manages vehicle list and active vehicle
class VehicleProvider with ChangeNotifier {
  static const String _boxName = 'vehicles';
  Box<Vehicle>? _vehicleBox;
  Vehicle? _activeVehicle;
  final _uuid = const Uuid();

  /// Get all vehicles
  List<Vehicle> get vehicles {
    if (_vehicleBox == null) return [];
    return _vehicleBox!.values.toList();
  }

  /// Get active vehicle
  Vehicle? get activeVehicle => _activeVehicle;

  /// Check if there are any vehicles
  bool get hasVehicles => vehicles.isNotEmpty;

  /// Initialize the provider
  Future<void> initialize() async {
    try {
      _vehicleBox = await Hive.openBox<Vehicle>(_boxName);

      // Load active vehicle (default or first)
      final defaultVehicle = vehicles.firstWhere(
        (v) => v.isDefault,
        orElse: () => vehicles.isNotEmpty
            ? vehicles.first
            : throw StateError('No vehicles'),
      );
      if (vehicles.isNotEmpty) {
        _activeVehicle = defaultVehicle;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error initializing VehicleProvider: $e');
    }
  }

  /// Add a new vehicle
  Future<void> addVehicle(Vehicle vehicle) async {
    if (_vehicleBox == null) return;

    // If this is the first vehicle or marked as default, set it as default
    if (vehicles.isEmpty || vehicle.isDefault) {
      // Unset all other defaults
      for (var v in vehicles) {
        if (v.isDefault) {
          final updated = v.copyWith(isDefault: false);
          await v.save();
        }
      }
      vehicle = vehicle.copyWith(isDefault: true);
    }

    await _vehicleBox!.put(vehicle.id, vehicle);

    // Set as active if it's the default or first vehicle
    if (vehicle.isDefault || _activeVehicle == null) {
      _activeVehicle = vehicle;
    }

    notifyListeners();
  }

  /// Update an existing vehicle
  Future<void> updateVehicle(Vehicle vehicle) async {
    if (_vehicleBox == null) return;

    final updated = vehicle.copyWith(updatedAt: DateTime.now());

    // If setting as default, unset all others
    if (updated.isDefault) {
      for (var v in vehicles) {
        if (v.id != updated.id && v.isDefault) {
          final undefaulted = v.copyWith(isDefault: false);
          await _vehicleBox!.put(v.id, undefaulted);
        }
      }
    }

    await _vehicleBox!.put(updated.id, updated);

    // Update active vehicle if it's the same one
    if (_activeVehicle?.id == updated.id) {
      _activeVehicle = updated;
    }

    notifyListeners();
  }

  /// Delete a vehicle
  Future<void> deleteVehicle(String vehicleId) async {
    if (_vehicleBox == null) return;

    await _vehicleBox!.delete(vehicleId);

    // If deleted vehicle was active, set another as active
    if (_activeVehicle?.id == vehicleId) {
      if (vehicles.isNotEmpty) {
        _activeVehicle = vehicles.first;
      } else {
        _activeVehicle = null;
      }
    }

    notifyListeners();
  }

  /// Set active vehicle
  void setActiveVehicle(Vehicle vehicle) {
    _activeVehicle = vehicle;
    notifyListeners();
  }

  /// Set vehicle as default
  Future<void> setDefaultVehicle(String vehicleId) async {
    if (_vehicleBox == null) return;

    // Unset all defaults
    for (var v in vehicles) {
      if (v.isDefault) {
        final updated = v.copyWith(isDefault: false);
        await _vehicleBox!.put(v.id, updated);
      }
    }

    // Set new default
    final vehicle = _vehicleBox!.get(vehicleId);
    if (vehicle != null) {
      await _vehicleBox!.put(vehicleId, vehicle.copyWith(isDefault: true));
      _activeVehicle = vehicle.copyWith(isDefault: true);
      notifyListeners();
    }
  }

  /// Create a new vehicle with generated ID
  Vehicle createVehicle({
    required String name,
    required VehicleType type,
    required double height,
    required double width,
    required double length,
    required double weight,
    required int numberOfAxles,
    bool hasTrailer = false,
    double? trailerLength,
    bool isDefault = false,
  }) {
    return Vehicle(
      id: _uuid.v4(),
      name: name,
      type: type,
      height: height,
      width: width,
      length: length,
      weight: weight,
      numberOfAxles: numberOfAxles,
      hasTrailer: hasTrailer,
      trailerLength: trailerLength,
      isDefault: isDefault,
    );
  }

  /// Validate vehicle dimensions
  String? validateVehicle(Vehicle vehicle) {
    if (vehicle.name.trim().isEmpty) {
      return 'Nome do veículo é obrigatório';
    }
    if (vehicle.height <= 0 || vehicle.height > 10) {
      return 'Altura deve estar entre 0 e 10 metros';
    }
    if (vehicle.width <= 0 || vehicle.width > 5) {
      return 'Largura deve estar entre 0 e 5 metros';
    }
    if (vehicle.length <= 0 || vehicle.length > 30) {
      return 'Comprimento deve estar entre 0 e 30 metros';
    }
    if (vehicle.weight <= 0 || vehicle.weight > 50000) {
      return 'Peso deve estar entre 0 e 50.000 kg';
    }
    if (vehicle.numberOfAxles < 2 || vehicle.numberOfAxles > 6) {
      return 'Número de eixos deve estar entre 2 e 6';
    }
    if (vehicle.hasTrailer &&
        (vehicle.trailerLength == null || vehicle.trailerLength! <= 0)) {
      return 'Comprimento do reboque é obrigatório quando há reboque';
    }
    return null;
  }

  @override
  void dispose() {
    _vehicleBox?.close();
    super.dispose();
  }
}
