import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/vehicle.dart';

/// App settings and preferences
class SettingsProvider with ChangeNotifier {
  static const String _unitSystemKey = 'unit_system';
  static const String _languageKey = 'language';
  static const String _avoidTollsKey = 'avoid_tolls';
  static const String _avoidUnpavedKey = 'avoid_unpaved';
  static const String _prioritizeSafetyKey = 'prioritize_safety';
  static const String _showFuelStationsKey = 'show_fuel_stations';
  static const String _safetyMarginKey = 'safety_margin';
  static const String _onboardingCompletedKey = 'onboarding_completed';

  SharedPreferences? _prefs;

  // Settings
  UnitSystem _unitSystem = UnitSystem.metric;
  String _language = 'pt';
  bool _avoidTolls = false;
  bool _avoidUnpaved = false;
  bool _prioritizeSafety = true;
  bool _showFuelStations = true;
  double _safetyMargin = 0.2; // in meters
  bool _onboardingCompleted = false;

  // Getters
  UnitSystem get unitSystem => _unitSystem;
  String get language => _language;
  bool get avoidTolls => _avoidTolls;
  bool get avoidUnpaved => _avoidUnpaved;
  bool get prioritizeSafety => _prioritizeSafety;
  bool get showFuelStations => _showFuelStations;
  double get safetyMargin => _safetyMargin;
  bool get onboardingCompleted => _onboardingCompleted;

  /// Initialize settings from SharedPreferences
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();

    // Load settings
    final unitSystemString = _prefs!.getString(_unitSystemKey);
    if (unitSystemString != null) {
      _unitSystem = UnitSystem.values.firstWhere(
        (e) => e.toString() == unitSystemString,
        orElse: () => UnitSystem.metric,
      );
    }

    _language = _prefs!.getString(_languageKey) ?? 'pt';
    _avoidTolls = _prefs!.getBool(_avoidTollsKey) ?? false;
    _avoidUnpaved = _prefs!.getBool(_avoidUnpavedKey) ?? false;
    _prioritizeSafety = _prefs!.getBool(_prioritizeSafetyKey) ?? true;
    _showFuelStations = _prefs!.getBool(_showFuelStationsKey) ?? true;
    _safetyMargin = _prefs!.getDouble(_safetyMarginKey) ?? 0.2;
    _onboardingCompleted = _prefs!.getBool(_onboardingCompletedKey) ?? false;

    notifyListeners();
  }

  /// Set unit system
  Future<void> setUnitSystem(UnitSystem system) async {
    _unitSystem = system;
    await _prefs?.setString(_unitSystemKey, system.toString());
    notifyListeners();
  }

  /// Set language
  Future<void> setLanguage(String lang) async {
    _language = lang;
    await _prefs?.setString(_languageKey, lang);
    notifyListeners();
  }

  /// Set avoid tolls
  Future<void> setAvoidTolls(bool value) async {
    _avoidTolls = value;
    await _prefs?.setBool(_avoidTollsKey, value);
    notifyListeners();
  }

  /// Set avoid unpaved roads
  Future<void> setAvoidUnpaved(bool value) async {
    _avoidUnpaved = value;
    await _prefs?.setBool(_avoidUnpavedKey, value);
    notifyListeners();
  }

  /// Set prioritize safety
  Future<void> setPrioritizeSafety(bool value) async {
    _prioritizeSafety = value;
    await _prefs?.setBool(_prioritizeSafetyKey, value);
    notifyListeners();
  }

  /// Set show fuel stations
  Future<void> setShowFuelStations(bool value) async {
    _showFuelStations = value;
    await _prefs?.setBool(_showFuelStationsKey, value);
    notifyListeners();
  }

  /// Set safety margin
  Future<void> setSafetyMargin(double value) async {
    _safetyMargin = value;
    await _prefs?.setDouble(_safetyMarginKey, value);
    notifyListeners();
  }

  /// Mark onboarding as completed
  Future<void> completeOnboarding() async {
    _onboardingCompleted = true;
    await _prefs?.setBool(_onboardingCompletedKey, true);
    notifyListeners();
  }

  /// Reset onboarding (for testing)
  Future<void> resetOnboarding() async {
    _onboardingCompleted = false;
    await _prefs?.setBool(_onboardingCompletedKey, false);
    notifyListeners();
  }

  /// Clear all settings
  Future<void> clearAll() async {
    await _prefs?.clear();
    _unitSystem = UnitSystem.metric;
    _language = 'pt';
    _avoidTolls = false;
    _avoidUnpaved = false;
    _prioritizeSafety = true;
    _showFuelStations = true;
    _safetyMargin = 0.2;
    _onboardingCompleted = false;
    notifyListeners();
  }
}
