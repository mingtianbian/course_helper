import 'package:uuid/uuid.dart';

/// 常量配置
class Constant {
  // 雨课堂腾讯验证码
  static const tCaptchaAppId = '2091064951';
}

class EncryptionUtil {
  /// UID生成 用于登录识别设备
  static String getUniqueId() {
    return getUuid().replaceAll(r'-', '');
  }

  static String getUuid() {
    const uuid = Uuid();
    return uuid.v4();
  }
}