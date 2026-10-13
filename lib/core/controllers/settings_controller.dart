import 'package:flutter/foundation.dart';
import '../models/store_settings_model.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';

class SettingsController extends ChangeNotifier {
  static const String settingsId = 'settings_1';

  StoreSettings? _settings;
  bool _loaded = false;

  StoreSettings? get settings => _settings;

  Future<void> load() async {
    if (_loaded) return;
    try {
      final row = await SupabaseService.fetchSettings(settingsId);
      if (row != null) {
        _settings = StoreSettings.fromRow(row);
      } else {
        final local = await StorageService.loadSettings();
          await SupabaseService.upsertSettings(local.toRow(settingsId));
          _settings = local;
      }
    } catch (e) {
      debugPrint('Settings load error: $e');
      _settings = await StorageService.loadSettings();
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> save(StoreSettings newSettings) async {
    _settings = newSettings;
    notifyListeners();
    try {
      await SupabaseService.upsertSettings(newSettings.toRow(settingsId));
    } catch (e) {
      debugPrint('Settings save error: $e');
      await StorageService.saveSettings(newSettings);
    }
  }
}
