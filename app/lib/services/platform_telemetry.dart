import 'package:flutter/services.dart';

class PlatformTelemetry {
  static const MethodChannel _channel = MethodChannel('com.qmul.ecoaudit/telemetry');

  /// Fetches the current battery current in microamperes (uA).
  /// Returns a simulated value if running on unsupported platforms (like desktop simulators).
  static Future<double> getBatteryCurrentNow() async {
    try {
      final int? current = await _channel.invokeMethod<int>('getBatteryCurrentNow');
      return current?.toDouble() ?? 0.0;
    } on PlatformException {
      // Simulated baseline current (~150mA to 250mA) for desktop testing
      return 150000.0 + (DateTime.now().millisecondsSinceEpoch % 100) * 1000.0;
    } catch (_) {
      return 180000.0;
    }
  }

  /// Fetches the current battery voltage in millivolts (mV).
  static Future<double> getBatteryVoltageNow() async {
    try {
      final double? voltage = await _channel.invokeMethod<double>('getBatteryVoltageNow');
      return voltage ?? 3800.0;
    } on PlatformException {
      return 3800.0 + (DateTime.now().millisecondsSinceEpoch % 5) * 10.0;
    } catch (_) {
      return 3800.0;
    }
  }

  /// Fetches the current battery temperature in Celsius (°C).
  static Future<double> getBatteryTemperature() async {
    try {
      final double? temp = await _channel.invokeMethod<double>('getBatteryTemperature');
      return temp ?? 25.0;
    } on PlatformException {
      return 26.5;
    } catch (_) {
      return 25.0;
    }
  }

  /// Fetches high-precision system time in nanoseconds.
  static Future<int> getSystemTimeNanos() async {
    try {
      final int? nanos = await _channel.invokeMethod<int>('getSystemTimeNanos');
      return nanos ?? (DateTime.now().microsecondsSinceEpoch * 1000);
    } on PlatformException {
      return DateTime.now().microsecondsSinceEpoch * 1000;
    } catch (_) {
      return DateTime.now().microsecondsSinceEpoch * 1000;
    }
  }
}
