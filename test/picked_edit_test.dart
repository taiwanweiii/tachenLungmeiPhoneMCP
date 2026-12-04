import 'package:curtain_mcp_flutter/features/cabinet/cabinet_sync.dart';
import 'package:curtain_mcp_flutter/features/cabinet/cabinet_web_controller.dart';
import 'package:curtain_mcp_flutter/services/chat_orchestrator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const a01 = PickedItem('A01', '單門衣櫃', 2,
      specs: {'width': 600}, actual: {'width': 600, 'direction': 'L'}, defaults: {'marginB': 0});
  const a02 = PickedItem('A02', '雙門衣櫃', 1);
  const a01Left = PickedItem('A01', '單門衣櫃', 1, wall: 'left');

  group('用講的修改已選櫃子', () {
    test('刪掉：整項刪；帶數量就只少幾個', () {
      var r = applyPickedEdit([a01, a02], {'action': 'remove', 'productNo': 'a02'});
      expect(r.items.map((p) => p.productNo), ['A01']);
      r = applyPickedEdit([a01, a02], {'action': 'remove', 'productNo': 'A01', 'quantity': 1});
      expect(r.items.first.quantity, 1);
      r = applyPickedEdit([a01, a02], {'action': 'remove', 'productNo': 'A01', 'quantity': 5});
      expect(r.items.map((p) => p.productNo), ['A02']);
    });

    test('改數量：改成幾個；0 等於刪掉', () {
      var r = applyPickedEdit([a01, a02], {'action': 'quantity', 'productNo': 'A02', 'quantity': 3});
      expect(r.items.last.quantity, 3);
      r = applyPickedEdit([a01, a02], {'action': 'quantity', 'productNo': 'A02', 'quantity': 0});
      expect(r.items.map((p) => p.productNo), ['A01']);
      expect(applyPickedEdit([a01], {'action': 'quantity', 'productNo': 'A01'}).error, isNotNull);
    });

    test('改規格：合進原本的規格、要重新核對（實際值清掉）、列在要重新列規格的那幾項', () {
      final r = applyPickedEdit([a01, a02], {
        'action': 'update',
        'productNo': 'A01',
        'specs': {'width': 450, 'marginB': 10},
      });
      final p = r.items.first;
      expect(p.specs, {'width': 450, 'marginB': 10});
      expect(p.defaults.containsKey('marginB'), isFalse); // 改過的就不再是預設
      expect(p.verified, isFalse);
      expect(p.quantity, 2);
      expect(r.respec.single.productNo, 'A01');
      expect(r.items.map((x) => x.productNo), ['A01', 'A02']); // 位置不變
    });

    test('改完跟另一項一樣就合併數量', () {
      const b = PickedItem('A01', '單門衣櫃', 1, specs: {'width': 450});
      final r = applyPickedEdit([a01, b], {
        'action': 'update',
        'productNo': 'A01',
        'index': 1,
        'specs': {'width': 450},
      });
      expect(r.items.single.quantity, 3);
    });

    test('同品號好幾項：用第幾項指定，沒指定改最後一項；找不到回錯誤、清單不變', () {
      var r = applyPickedEdit([a01, a01Left], {'action': 'remove', 'productNo': 'A01', 'index': 1});
      expect(r.items.single.wall, 'left');
      r = applyPickedEdit([a01, a01Left], {'action': 'remove', 'productNo': 'A01'});
      expect(r.items.single.wall, isNull);
      r = applyPickedEdit([a01], {'action': 'remove', 'productNo': 'B01'});
      expect(r.error, contains('B01'));
      expect(r.items, [a01]);
      expect(applyPickedEdit([a01], {'action': 'remove', 'productNo': 'A01', 'index': 3}).error, isNotNull);
    });

    test('AI 的參數整理', () {
      expect(
          ChatOrchestrator.parsePickedEdit(
              {'action': 'Update', 'productNo': 'A01', 'width': 450, 'index': '2'}),
          {'action': 'update', 'productNo': 'A01', 'index': 2, 'specs': {'width': 450}});
      expect(ChatOrchestrator.parsePickedEdit({'action': 'remove'}), isNull);
      expect(ChatOrchestrator.parsePickedEdit({'action': 'add', 'productNo': 'A01'}), isNull);
    });
  });
}
