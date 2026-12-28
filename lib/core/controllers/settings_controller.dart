import 'dart:convert';
import '../branch_filter.dart';

import 'package:flutter/foundation.dart';
import '../models/store_settings_model.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';

class SettingsController extends ChangeNotifier {
  StoreSettings? _settings;
  bool _loaded = false;
  String get _rowId => BranchFilter.settingsId == 1 ? 'store' : 'store_branch_${BranchFilter.settingsId}';

  StoreSettings? get settings => _settings;
  bool get isLoaded => _loaded;

  List<StoreShift> _parseShifts(dynamic raw) {
    final out = <StoreShift>[];
    try {
      dynamic data = raw;
      if (data is String) data = jsonDecode(data);
      if (data is List) {
        for (final e in data) {
          if (e is Map) {
            out.add(StoreShift(
              id: (e['id'] as String?) ?? 's${out.length}',
              label: (e['label'] as String?) ?? '',
              openTime: (e['openTime'] as String?) ?? '',
              closeTime: (e['closeTime'] as String?) ?? '',
              phone: (e['phone'] as String?) ?? '',
              whatsapp: e['whatsapp'] as String?,
            ));
          }
        }
      }
    } catch (e) {
      debugPrint('Parse shifts error: $e');
    }
    return out;
  }

  Future<void> load() async {
    if (_loaded) return;
    try {
      final row = await SupabaseService.client.from('store_settings').select().eq('branch_id', BranchFilter.settingsId).maybeSingle();
      if (row != null) {
        _rowId = (row['id'] as String?) ?? 'store';
        _settings = StoreSettings(
          address: (row['address'] as String?) ?? '',
          mapUrl: (row['map_url'] as String?) ?? '',
          shopPhone: (row['shop_phone'] as String?) ?? (row['shopPhone'] as String?) ?? '',
          politeNote: (row['polite_note'] as String?) ?? (row['politeNote'] as String?) ?? '',
          shifts: _parseShifts(row['shifts']),
        );
        await StorageService.saveSettings(_settings!);
        _loaded = true;
      } else {
        _settings = await StorageService.loadSettings();
        _loaded = true;
      }
    } catch (e) {
      debugPrint('Settings cloud load error: $e');
      _settings ??= await StorageService.loadSettings();
      _loaded = false;
    }
    notifyListeners();
  }

  Future<void> save(StoreSettings newSettings) async {
    _settings = newSettings;
    notifyListeners();
    await StorageService.saveSettings(newSettings);
    try {
      await SupabaseService.client.from('store_settings').upsert({
        'id': _rowId, 'branch_id': BranchFilter.settingsId,
        'address': newSettings.address,
        'map_url': newSettings.mapUrl,
        'shop_phone': newSettings.shopPhone,
        'polite_note': newSettings.politeNote,
        'shifts': [for (final s in newSettings.shifts) s.toJson()],
      });
      _loaded = true;
    } catch (e) {
      debugPrint('Settings cloud save error: $e');
    }
  }
}