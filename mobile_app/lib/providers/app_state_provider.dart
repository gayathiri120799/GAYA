import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/seed_data.dart';
import '../core/services/analytics_service.dart';

/// Holds app-wide UI preferences: theme mode, selected Indian location, tab index.
class AppStateProvider extends ChangeNotifier {
  static const _kDarkMode = 'bbi_dark_mode';
  static const _kRegion = 'bbi_region';
  static const _kState = 'bbi_state';
  static const _kDistrict = 'bbi_district';
  static const _kAnalyticsOptIn = 'bbi_analytics_opt_in';

  ThemeMode _themeMode = ThemeMode.light;
  String _selectedRegion = 'South';
  String _selectedState = 'Tamil Nadu';
  String _selectedDistrict = 'Chennai';
  bool _analyticsOptIn = true;
  int _currentTab = 0;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  String get selectedRegion => _selectedRegion;
  String get selectedState => _selectedState;
  String get selectedDistrict => _selectedDistrict;
  bool get analyticsOptIn => _analyticsOptIn;
  int get currentTab => _currentTab;

  String get locationLabel => '$_selectedDistrict, $_selectedState';

  Future<void> loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _themeMode =
        (prefs.getBool(_kDarkMode) ?? false) ? ThemeMode.dark : ThemeMode.light;
    _selectedRegion = prefs.getString(_kRegion) ?? 'South';
    _selectedState = prefs.getString(_kState) ?? 'Tamil Nadu';
    _selectedDistrict = prefs.getString(_kDistrict) ?? 'Chennai';
    _analyticsOptIn = prefs.getBool(_kAnalyticsOptIn) ?? true;
    AnalyticsService.instance.setEnabled(_analyticsOptIn);
    notifyListeners();
  }

  void setTab(int index) {
    if (_currentTab == index) return;
    _currentTab = index;
    notifyListeners();
  }

  Future<void> toggleDarkMode(bool enabled) async {
    _themeMode = enabled ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDarkMode, enabled);
  }

  Future<void> setAnalyticsOptIn(bool enabled) async {
    _analyticsOptIn = enabled;
    AnalyticsService.instance.setEnabled(enabled);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAnalyticsOptIn, enabled);
  }

  Future<void> setLocation({
    required String region,
    required String state,
    required String district,
  }) async {
    _selectedRegion = region;
    _selectedState = state;
    _selectedDistrict = district;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kRegion, region);
    await prefs.setString(_kState, state);
    await prefs.setString(_kDistrict, district);
  }

  List<String> statesForRegion(String region) =>
      BankBridgeSeedData.regions[region] ?? const [];

  List<String> districtsForState(String state) =>
      BankBridgeSeedData.districts[state] ?? const [];
}
