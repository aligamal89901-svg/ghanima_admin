import 'dart:convert';
import '../branch_filter.dart';

import 'package:flutter/foundation.dart';
import '../models/store_settings_model.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';

class SettingsController extends ChangeNotifier {
  StoreSettings? _settings;
  bool _loaded = false;

  /// صف الإعدادات الخاص بفرع محدد (صف واحد لكل فرع).
  static String rowIdFor(int branchId) => branchId == 2 ? 'store_branch_2' : 'store';

  static StoreSettings emptySettings() => const StoreSettings(address: '', mapUrl: '', shopPhone: '', politeNote: '', shifts: []);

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
    final branchId = BranchFilter.settingsId;
    try {
      final row = await SupabaseService.client.from('store_settings').select().eq('branch_id', branchId).maybeSingle();
      if (row != null) {
        _settings = StoreSettings(
          address: (row['address'] as String?) ?? '',
          mapUrl: (row['map_url'] as String?) ?? '',
          shopPhone: (row['shop_phone'] as String?) ?? (row['shopPhone'] as String?) ?? '',
          politeNote: (row['polite_note'] as String?) ?? (row['politeNote'] as String?) ?? '',
          shifts: _parseShifts(row['shifts']),
        );
        await StorageService.saveSettingsFor(branchId, _settings!);
        _loaded = true;
      } else {
        // لا صف لهذا الفرع: كاش هذا الفرع فقط، وإلا فاضي — لا بيانات فرع آخر.
        _settings = await StorageService.loadSettingsFor(branchId) ?? emptySettings();
        _loaded = true;
      }
    } catch (e) {
      debugPrint('Settings cloud load error: $e');
      _settings = await StorageService.loadSettingsFor(branchId) ?? _settings;
      _loaded = false;
    }
    notifyListeners();
  }

  Future<void> save(StoreSettings newSettings, {int? branchId}) async {
    // الفرع يُمرَّر صراحةً حتى لا يُكتب نص فرع في صف فرع آخر لو تغيّر الاختيار.
    final id = branchId ?? BranchFilter.settingsId;
    _settings = newSettings;
    notifyListeners();
    await StorageService.saveSettingsFor(id, newSettings);
    try {
      await SupabaseService.client.from('store_settings').upsert({
        'id': rowIdFor(id), 'branch_id': id,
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