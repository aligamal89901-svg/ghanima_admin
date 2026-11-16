import 'package:shared_preferences/shared_preferences.dart';
import 'push_service.dart';
import '../models/driver_model.dart';

class DriverSession {
  static Driver? _current;
  static Driver? get current => _current;
  static bool get isLoggedIn => _current != null;

  static Future<void> login(Driver driver) async {
    _current = driver;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('driver_id', driver.id);
    await prefs.setString('driver_name', driver.name);
    await prefs.setString('driver_phone', driver.phone);
    await prefs.setString('driver_vehicle', driver.vehicleType);
    await prefs.setString('driver_photo', driver.photoUrl ?? '');
    await PushService.register(app: 'admin', role: 'driver', driverId: driver.id);
    await prefs.setDouble('driver_fee', driver.deliveryFee);
    await prefs.setDouble('driver_min', driver.minOrder);
    await prefs.setInt('driver_time', driver.avgTimeMinutes);
  }

  static Future<Driver?> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('driver_id');
    if (id == null || id.isEmpty) return null;
    final photo = prefs.getString('driver_photo') ?? '';
    final driver = Driver(
      id: id,
      name: prefs.getString('driver_name') ?? '',
      phone: prefs.getString('driver_phone') ?? '',
      vehicleType: prefs.getString('driver_vehicle') ?? 'motorcycle',
      deliveryFee: prefs.getDouble('driver_fee') ?? 0,
      minOrder: prefs.getDouble('driver_min') ?? 0,
      avgTimeMinutes: prefs.getInt('driver_time') ?? 30,
      photoUrl: photo.isEmpty ? null : photo,
    );
    _current = driver;
    return driver;
  }

  static Future<void> logout() async {
    _current = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('driver_id');
    await prefs.remove('driver_name');
    await prefs.remove('driver_phone');
    await prefs.remove('driver_vehicle');
    await prefs.remove('driver_photo');
    await prefs.remove('driver_fee');
    await prefs.remove('driver_min');
    await prefs.remove('driver_time');
  }
}