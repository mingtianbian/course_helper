import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:course_helper/api/api_service.dart';
import 'package:course_helper/pages/courses/list.dart';
import 'package:course_helper/platform.dart';
import 'package:course_helper/session/account.dart';
import 'package:course_helper/utils/storage.dart';

class _FakeHttpOverrides extends HttpOverrides {
  final Map<String, Object?> Function(Uri uri) handler;

  _FakeHttpOverrides(this.handler);

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _FakeHttpClient(handler);
}

class _FakeHttpClient implements HttpClient {
  final Map<String, Object?> Function(Uri uri) handler;

  _FakeHttpClient(this.handler);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeHttpClientRequest(url, handler);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClientRequest implements HttpClientRequest {
  final Uri url;
  final Map<String, Object?> Function(Uri uri) handler;
  final _headers = _FakeHttpHeaders();

  _FakeHttpClientRequest(this.url, this.handler);

  @override
  HttpHeaders get headers => _headers;

  @override
  bool followRedirects = false;

  @override
  int maxRedirects = 5;

  @override
  bool persistentConnection = true;

  @override
  int contentLength = -1;

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }

  @override
  Future<HttpClientResponse> close() async {
    final body = jsonEncode(handler(url));
    return _FakeHttpClientResponse(utf8.encode(body));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  final List<int> _bytes;
  final _headers = _FakeHttpHeaders()
    ..set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');

  _FakeHttpClientResponse(this._bytes);

  @override
  int get statusCode => 200;

  @override
  String get reasonPhrase => 'OK';

  @override
  int get contentLength => _bytes.length;

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => false;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  HttpHeaders get headers => _headers;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  List<Cookie> get cookies => const [];

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_bytes).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpHeaders implements HttpHeaders {
  final Map<String, List<String>> _map = {};

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    final key = preserveHeaderCase ? name : name.toLowerCase();
    _map.putIfAbsent(key, () => []).add(value.toString());
  }

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    final key = preserveHeaderCase ? name : name.toLowerCase();
    _map[key] = [value.toString()];
  }

  @override
  void forEach(void Function(String name, List<String> values) action) {
    _map.forEach(action);
  }

  @override
  List<String>? operator [](String name) => _map[name.toLowerCase()];

  @override
  String? value(String name) => _map[name.toLowerCase()]?.first;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> initAppState({required bool loggedIn}) async {
    final values = <String, Object>{
      'current_platform': 'rainclassroom',
    };
    if (loggedIn) {
      values['rainclassroom_current_session'] = '12345';
      values['rainclassroom_accounts'] = jsonEncode([
        {
          'uid': '12345',
          'name': 'Test User',
          'phone': '13800000000',
          'avatar': '',
          'status': true,
        },
      ]);
    }

    SharedPreferences.setMockInitialValues(values);
    await StorageManager.initialize();
    await ApiService.initialize();
    await PlatformManager().initialize();
    await AccountManager.initialize();
  }

  testWidgets('雨课堂未登录时课程页不触发下拉刷新', (WidgetTester tester) async {
    await initAppState(loggedIn: false);

    await tester.pumpWidget(
      const MaterialApp(
        home: CoursesPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('暂无正在上课的课程'), findsOneWidget);
    expect(find.text('下拉刷新'), findsNothing);

    await tester.drag(find.text('暂无正在上课的课程'), const Offset(0, 300));
    await tester.pumpAndSettle();

    expect(find.text('刷新失败，请稍后重试'), findsNothing);
  });

  testWidgets('雨课堂登录后空页面与单门课程列表均支持下拉手动刷新', (WidgetTester tester) async {
    int onLessonRequestCount = 0;

    await HttpOverrides.runZoned(() async {
      await initAppState(loggedIn: true);

      await tester.pumpWidget(
        const MaterialApp(
          home: CoursesPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 初始无正在上课的课程
      expect(find.text('暂无正在上课的课程'), findsOneWidget);
      expect(find.text('下拉刷新'), findsOneWidget);
      expect(onLessonRequestCount, 1);

      // 空状态下拉手动刷新 -> 返回 1 门正在上课的课程
      await tester.fling(
        find.text('暂无正在上课的课程'),
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();

      expect(onLessonRequestCount, 2);
      expect(find.text('高等数学'), findsOneWidget);
      expect(find.text('张老师'), findsOneWidget);

      // 仅有 1 门课程（未铺满屏幕）时，下拉手动刷新仍可触发 -> 下课变回空状态
      await tester.fling(
        find.text('高等数学'),
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();

      expect(onLessonRequestCount, 3);
      expect(find.text('暂无正在上课的课程'), findsOneWidget);
      expect(find.text('下拉刷新'), findsOneWidget);
    }, createHttpClient: (context) {
      return _FakeHttpOverrides((uri) {
        if (uri.path.contains('/api/v3/classroom/on-lesson')) {
          onLessonRequestCount++;
          if (onLessonRequestCount == 2) {
            return {
              'code': 0,
              'data': {
                'onLessonClassrooms': [
                  {
                    'courseId': '1001',
                    'lessonId': 'lesson_1',
                  },
                ],
              },
            };
          }
          return {
            'code': 0,
            'data': {
              'onLessonClassrooms': <dynamic>[],
            },
          };
        }
        if (uri.path.contains('/v/course_meta/learning_list/')) {
          return {
            'data': [
              {
                'course_id': 1001,
                'classroom_id': 2001,
                'course_name': '高等数学',
                'classroom_name': '高数一班',
                'teacher': {
                  'name': '张老师',
                  'avatar': '',
                },
              },
            ],
          };
        }
        return {'code': 0, 'data': {}};
      }).createHttpClient(context);
    });
  });
}
