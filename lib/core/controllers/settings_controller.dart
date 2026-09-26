import 'package:flutter/foundation.dart';
import '../models/store_settings_model.dart';
import '../services/storage_service.dart';

class SettingsController extends ChangeNotifier {
  StoreSettings? _settings;
  bool _loaded = false;

  StoreSettings? get settings => _settings;

  Future<void> load() async {
    if (_loaded) return;
    _settings = await StorageService.loadSettings();
    _loaded = true;
    notifyListeners();
  }

  Future<void> save(StoreSettings newSettings) async {
    _settings = newSettings;
    notifyListeners();
    await StorageService.saveSettings(newSettings);
  }
}