import 'package:curtain_mcp_flutter/features/cabinet/cabinet_web_controller.dart';
import 'package:curtain_mcp_flutter/services/web_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('看畫面：把背景頁（暫存的樣子）叫到最上面', () {
    late WebSession session;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      session = WebSession();
      await session.init();
    });

    test('背景頁開著：顯示到按返回為止，收回後恢復看不見', () async {
      final bg = CabinetWebController(session, background: true);
      await bg.openCase('2612006');
      var done = false;
      final f = bg.showUntilClosed('案件 2612006・主臥／牆面1').then((_) => done = true);
      expect(bg.shown, isTrue);
      expect(bg.shownTitle, '案件 2612006・主臥／牆面1');
      await Future<void>.delayed(Duration.zero);
      expect(done, isFalse);

      // 預設只佔對話區，可以放大／縮小；下次打開又是只佔對話區
      expect(bg.shownFull, isFalse);
      bg.toggleShownFull();
      expect(bg.shownFull, isTrue);
      bg.toggleShownFull();
      expect(bg.shownFull, isFalse);
      bg.toggleShownFull();

      bg.hideShown();
      await f;
      expect(bg.shown, isFalse);
      expect(done, isTrue);

      final again = bg.showUntilClosed('y');
      expect(bg.shownFull, isFalse);
      bg.hideShown();
      await again;
    });

    test('顯示中背景頁被關掉：一樣結束', () async {
      final bg = CabinetWebController(session, background: true);
      await bg.openCase('2612006');
      final f = bg.showUntilClosed('x');
      bg.close();
      await f;
      expect(bg.shown, isFalse);
    });

    test('畫面上按「更新詢單」：網頁不自己存，App 收起畫面、交給聊天頁確認後再存', () async {
      final bg = CabinetWebController(session, background: true);
      await bg.openCase('2612006');
      CabinetWebController? from;
      Map<String, dynamic>? got;
      bg.onSaveRequested = (w, d) {
        from = w;
        got = d;
      };
      final f = bg.showUntilClosed('x');
      bg.onBridgeEvent({
        'type': 'saveRequested',
        'data': {'caseNo': '2612006', 'roomId': 'A', 'closetId': '1'},
      });
      await f;
      expect(bg.shown, isFalse);
      expect(from, same(bg));
      expect(got?['closetId'], '1');

      // 一般配置視窗：縮小，一樣交給聊天頁
      final main = CabinetWebController(session);
      await main.openCase('2612006');
      var called = 0;
      main.onSaveRequested = (_, __) => called++;
      main.onBridgeEvent({'type': 'saveRequested', 'data': {'caseNo': '2612006'}});
      expect(called, 1);
      expect(main.mode, CabinetPanelMode.mini);
    });

    test('背景頁沒開、或不是背景頁：不顯示', () async {
      final bg = CabinetWebController(session, background: true);
      await bg.showUntilClosed('x');
      expect(bg.shown, isFalse);

      final main = CabinetWebController(session);
      await main.openCase('2612006');
      await main.showUntilClosed('x');
      expect(main.shown, isFalse);
    });
  });
}
