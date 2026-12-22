import 'dart:async';

import 'api/api_service.dart';
import 'utils/storage.dart';
import 'utils/logger.dart';

/// 雨课堂服务器类型枚举
enum RainClassroomServerType {
  yuketang, // 雨课堂
  pro, // 荷塘雨课堂
  changjiang, // 长江雨课堂
  huanghe // 黄河雨课堂
}

/// 平台状态管理器（仅雨课堂）
class PlatformManager {
  static final PlatformManager _instance = PlatformManager._internal();
  factory PlatformManager() => _instance;
  PlatformManager._internal();

  static const _serverKey = 'current_server';
  RainClassroomServerType _currentServer = RainClassroomServerType.yuketang;

  /// 获取当前雨课堂服务器
  RainClassroomServerType get currentServer => _currentServer;

  /// 初始化服务器配置
  Future<void> initialize() async {
    try {
      final serverStr = StorageManager.prefs.getString(_serverKey);
      if (serverStr != null && serverStr.isNotEmpty) {
        switch (serverStr.toLowerCase()) {
          case 'yuketang':
            _currentServer = RainClassroomServerType.yuketang;
            break;
          case 'pro':
            _currentServer = RainClassroomServerType.pro;
            break;
          case 'changjiang':
            _currentServer = RainClassroomServerType.changjiang;
            break;
          case 'huanghe':
            _currentServer = RainClassroomServerType.huanghe;
            break;
        }
      }

      // 触发服务器变化回调，初始化 baseUrl 和 headers
      ApiService.onPlatformChange?.call();
    } catch (e) {
      logger.e('加载服务器设置失败：$e');
    }
  }

  /// 设置雨课堂服务器
  Future<void> setServer(RainClassroomServerType server) async {
    if (_currentServer != server) {
      _currentServer = server;
      try {
        StorageManager.prefs.setString(_serverKey, _currentServer.name);
      } catch (e) {
        logger.e('保存服务器失败：$e');
      }
      ApiService.onPlatformChange?.call();
    }
  }
}
