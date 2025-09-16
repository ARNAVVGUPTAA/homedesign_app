import 'package:flutter/services.dart';

class PermissionService {
  static const MethodChannel _channel = MethodChannel('ar_app/permissions');

  /// Check if camera permission is granted
  static Future<bool> isCameraPermissionGranted() async {
    try {
      final bool result =
          await _channel.invokeMethod('isCameraPermissionGranted');
      return result;
    } on PlatformException catch (e) {
      print('Error checking camera permission: $e');
      return false;
    }
  }

  /// Request camera permission
  static Future<bool> requestCameraPermission() async {
    try {
      final bool result =
          await _channel.invokeMethod('requestCameraPermission');
      return result;
    } on PlatformException catch (e) {
      print('Error requesting camera permission: $e');
      return false;
    }
  }

  /// Open app settings
  static Future<void> openAppSettings() async {
    try {
      await _channel.invokeMethod('openAppSettings');
    } on PlatformException catch (e) {
      print('Error opening app settings: $e');
    }
  }
}
