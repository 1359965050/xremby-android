import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/utils/logger.dart'; // 引用新位置的 Logger

class PermissionHelper {
  static Future<bool> checkStoragePermissions() async => _checkAndroidPermissions();

  static Future<bool> _checkAndroidPermissions() async {
    try {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      final sdkInt = androidInfo.version.sdkInt;

      if (sdkInt >= 33) {
        // Android 13+: 请求通知和媒体权限
        if (await Permission.notification.status.isDenied) {
          await Permission.notification.request();
        }
        final image = await Permission.photos.request();
        final video = await Permission.videos.request();
        final audio = await Permission.audio.request();

        if (image.isGranted || video.isGranted || audio.isGranted) return true;
      } else {
        // 旧版本: 存储权限
        if (await Permission.storage.request().isGranted) return true;
      }
      throw Exception('存储/媒体权限被拒绝');
    } catch (e) {
      locator<LogService>().w('权限检查失败', error: e, tag: 'Permission');
      return false;
    }
  }

}
