import 'package:dio/dio.dart';

import '../api/api_service.dart';
import '../models/user.dart';

class RCLoginApi extends Api {
  RCLoginApi([super.user]);
  /// 发送验证码
  static Future<Map<String, dynamic>?> sendCaptcha(String phone, String ticket, String rand) async {
    final url = '/api/v3/user/code/send';

    final jsonData = {
      'phoneNumber': phone,
      'email': '',
      'ticket': ticket,
      'rand': rand
    };

    final response = await ApiService.sendRequest(url, method: 'POST', body: jsonData, userId: '');
    return response?.data;
  }

  /// 验证验证码
  static Future<Map<String, dynamic>?> verifyCaptcha(String phone, String code) async {
    final url = '/api/v3/user/code/verify';

    final jsonData = {
      'phoneNumber': phone,
      'email': '',
      'code': code
    };

    final response = await ApiService.sendRequest(url, method: 'POST', body: jsonData, userId: '');
    return response?.data;
  }

  /// 验证码 密码登录
  static Future<Map<String, dynamic>?> login(int loginType, String account, String code, String ticket, String rand) async {
    final url = '/api/v3/user/login/app';

    final jsonData = {
      'type': loginType,
      'phoneNumber': '',
      'password': '',
      'email': '',
      'code': '',
      'pushDeviceId': ApiService.uniqueId,
      'ticket': ticket,
      'rand': rand
    };
    if (loginType == 2) {
      jsonData['password'] = code;
      if (account.contains('@')) {
        jsonData['email'] = account;
      } else {
        jsonData['type'] = 1;
        jsonData['phoneNumber'] = account;
      }
    } else if (loginType == 3) {
      jsonData['phoneNumber'] = account;
      jsonData['code'] = code;
    }

    final response = await ApiService.sendRequest(url, method: 'POST', body: jsonData, userId: '');
    return response?.data;
  }

  /// 获取用户信息
  Future<User?> getUserInfo() async {
    final url = '/v/course_meta/user_info';

    final response = await ApiService.sendRequest(url, userId: user?.uid);
    if (response == null) return null;

    final userProfile = response.data['data']['user_profile'];
    if (userProfile != null) {
      final user = User(
          uid: userProfile['user_id'].toString(),
          name: userProfile['name'] ?? '未知用户',
          avatar: userProfile['avatar'].isNotEmpty ?
          userProfile['avatar'] : (userProfile['avatar_96'] ?? ''), // avatar_96为默认头像
          phone: userProfile['phone_number'] ?? '未知手机号',
          school: userProfile['school'] ?? '未知学校',
          platform: 'rainClassroom'
      );
      return user;
    }
    return null;
  }

  /// 获取微信登录二维码的UUID和state
  static Future<List<String>?> getQRCodeUuid() async {
    final authParamUrl = '/api/v3/user/login/wechat-auth-param';
    var response = await ApiService.sendRequest(authParamUrl, method: 'POST', body:{}, userId: '');
    if (response == null) return null;
    
    final data = response.data['data'];

    final qrConnectUrl = 'https://open.weixin.qq.com/connect/qrconnect';
    final String state = data['state'];
    final params = {
      'appid': data['appId'] as String,
      'scope': 'snsapi_login',
      'redirect_uri': '${data['redirectUri']}?path=%2Fauthorize%2Fwx-qrlogin%3Fsuccess%3D1',
      'state': state,
      'login_type': 'jssdk',
      'self_redirect': 'true',
      'f': 'xml' // 如果没有则输出html
    };
    response = await ApiService.sendRequest(qrConnectUrl, params: params, responseType: ResponseType.plain, userId: '');
    if (response == null) return null;

    final xml = response.data;
    final uuidRegex = RegExp(r'<uuid><!\[CDATA\[(.+?)\]\]></uuid>', dotAll: true);
    final uuidMatch = uuidRegex.firstMatch(xml);
    
    if (uuidMatch != null) {
      return [uuidMatch.group(1)!, state];
    }
    return null;
  }

  /// 检查微信二维码授权状态
  static Future<String?> checkQRAuthStatus(String uuid, String state) async {
    final connectUrl = 'https://lp.open.weixin.qq.com/connect/l/qrconnect?uuid=$uuid';
    
    var response = await ApiService.sendRequest(connectUrl, responseType: ResponseType.plain, userId: ''); // 服务端在15秒后响应
    if (response == null) return null;

    final html = response.data;
    final errorCodeRegex = RegExp(r'window\.wx_errcode=(\d+)');
    final codeRegex = RegExp(r"window\.wx_code='(.+?)'");
    
    final errorCodeMatch = errorCodeRegex.firstMatch(html);
    final codeMatch = codeRegex.firstMatch(html);
    
    if (errorCodeMatch != null) {
      final errorCode = errorCodeMatch.group(1);
      
      if (errorCode == '405') {
        // 已授权
        if (codeMatch != null) {
          final callbackUrl = '/api/v3/user/login/wechat-web-callback';
          final params = {
            'path': '/authorize/wx-qrlogin?success=1',
            'code': codeMatch.group(1)!,
            'state': state
          };
          await ApiService.sendRequest(callbackUrl, params: params, responseType: ResponseType.plain, userId: '');
          // 重定向到 authorize/wx-qrlogin?success=1
        }
      }
      return errorCode;
    }
    return null;
  }

  /// 获取二维码信息（Windows）
  static Future<Map<String, dynamic>?> getQRCodeData() async {
    final url = '/api/v3/user/login/pre-info';
    final response = await ApiService.sendRequest(url, userId: '');
    if (response?.data['code'] == 0) {
      return await response?.data['data'];
      // qrContent qrImage token
    }
    return null;
  }

  /// 二维码登录
  static Future<Map<String, dynamic>?> loginQRCode(String token) async {
    final url = '/api/v3/user/login';
    final jsonData = {"token": token};
    final response = await ApiService.sendRequest(url, method: 'POST', body: jsonData, receiveTimeoutSeconds: 31, userId: ''); // 30秒后响应
    if (response?.data['code'] == 0) {
      return await response?.data['data'];
    }
    // 50001 SCAN_QR_CODE_TIMEOUT
    return null;
  }
}