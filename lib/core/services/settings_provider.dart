import 'package:flutter/material.dart';
import 'storage_service.dart';

enum MapStyle { satellite, classic, dark }
enum DistanceUnit { km, mi }

class SettingsProvider with ChangeNotifier {
  SettingsProvider(this._storageService) {
    _loadSettings();
  }

  final StorageService _storageService;

  String _language = 'es'; // default to Spanish
  MapStyle _mapStyle = MapStyle.classic;
  DistanceUnit _distanceUnit = DistanceUnit.km;

  String get language => _language;
  MapStyle get mapStyle => _mapStyle;
  DistanceUnit get distanceUnit => _distanceUnit;

  void _loadSettings() {
    _language = _storageService.getSetting('settings_language') ?? 'es';

    final mapStyleStr = _storageService.getSetting('settings_map_style') ?? 'classic';
    _mapStyle = MapStyle.values.firstWhere(
      (e) => e.name == mapStyleStr,
      orElse: () => MapStyle.classic,
    );

    final unitStr = _storageService.getSetting('settings_distance_unit') ?? 'km';
    _distanceUnit = DistanceUnit.values.firstWhere(
      (e) => e.name == unitStr,
      orElse: () => DistanceUnit.km,
    );
  }

  Future<void> setLanguage(String lang) async {
    _language = lang;
    await _storageService.saveSetting('settings_language', lang);
    notifyListeners();
  }

  Future<void> setMapStyle(MapStyle style) async {
    _mapStyle = style;
    await _storageService.saveSetting('settings_map_style', style.name);
    notifyListeners();
  }

  Future<void> setDistanceUnit(DistanceUnit unit) async {
    _distanceUnit = unit;
    await _storageService.saveSetting('settings_distance_unit', unit.name);
    notifyListeners();
  }
}
