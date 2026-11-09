import '../models/driver_model.dart';

class DriverSession {
  static Driver? _current;
  static Driver? get current => _current;
  static bool get isLoggedIn => _current != null;
  static void login(Driver driver) => _current = driver;
  static void logout() => _current = null;
}