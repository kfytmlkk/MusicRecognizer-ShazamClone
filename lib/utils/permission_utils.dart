import 'package:permission_handler/permission_handler.dart';

class PermissionUtils {
  /// Checks and requests microphone access.
  static Future<bool> requestMicrophonePermission() async {
    // Check current status
    var status = await Permission.microphone.status;

    if (status.isDenied || status.isPermanentlyDenied) {
      // Request or open settings if permanently denied
      status = await Permission.microphone.request();
    }

    // Return true if permission is granted
    return status.isGranted;
  }
}
