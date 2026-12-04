import 'package:curtain_mcp_flutter/features/cabinet/cabinet_transport.dart';
import 'package:curtain_mcp_flutter/features/cabinet/cabinet_web_controller.dart';
import 'package:curtain_mcp_flutter/services/web_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeTransport implements CabinetTransport {
  final calls = <(String, List<dynamic>)>[];
  final Map<String, Map<String, dynamic>> replies = {};

  @override
  Future<Map<String, dynamic>> call(String method, List<dynamic> args) async {
    calls.add((method, args));
    return replies[method] ?? {'ok': true};
  }

  @override
  Future<bool> hasBridge() async => false; // 換牆後新的橋接還沒掛上
  @override
  Future<bool> hasSession() async => true;
  @override
  Future<Map<String, dynamic>> signIn(String u, String p) async => {'ok': true};
  @override
  Future<void> reload(Uri uri) async {}
}

void main() {
  group('換看另一面牆', () {
    late WebSession session;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      session = WebSession();
      await session.init();
    });

    Future<(CabinetWebController, FakeTransport)> loaded() async {
      final bg = CabinetWebController(session, background: true);
      await bg.openCase('2612006', roomId: 'A', closetId: '1');
      final tp = FakeTransport();
      bg.transport = tp;
      bg.pageReady = true;
      return (bg, tp);
    }

    test('網頁支援 switchCase：不重新整理整頁，換網址、等新的橋接', () async {
      final (bg, tp) = await loaded();
      final key = bg.webKey;
      await bg.switchCase('2612006', roomId: 'A', closetId: '2');
      expect(tp.calls.single.$1, 'switchCase');
      expect(tp.calls.single.$2.single, {'caseNo': '2612006', 'roomId': 'A', 'closetId': '2'});
      expect(bg.targetUri!.queryParameters['closetId'], '2');
      expect(bg.pageReady, isFalse); // 要等新的那面牆 whenReady
      expect(bg.webKey, same(key)); // 同一個網頁元件，沒有重新載入
      bg.close();
    });

    test('網頁舊版不支援：改整頁載入（換新的網頁元件）', () async {
      final (bg, tp) = await loaded();
      tp.replies['switchCase'] = {'ok': false, 'message': '不支援的方法：switchCase'};
      final key = bg.webKey;
      await bg.switchCase('2612006', roomId: 'B', closetId: '1');
      expect(bg.webKey, isNot(same(key)));
      expect(bg.targetUri!.queryParameters['roomId'], 'B');
      bg.close();
    });

    test('網頁還沒就緒：直接整頁載入，不呼叫 switchCase', () async {
      final (bg, tp) = await loaded();
      bg.pageReady = false;
      await bg.switchCase('2612006', roomId: 'A', closetId: '2');
      expect(tp.calls, isEmpty);
      expect(bg.targetUri!.queryParameters['closetId'], '2');
      bg.close();
    });
  });
}
