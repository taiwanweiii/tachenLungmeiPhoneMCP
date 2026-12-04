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

    test('實際情況：A07 ×2 說「一個要 45、一個要 60」→ 拆成兩項', () {
      const a07 = PickedItem('A07', '單門收納櫃/2抽屜', 2, specs: {'width': 450});
      var items = [a01, a07];
      var r = applyPickedEdit(items, {'action': 'update', 'productNo': 'A07', 'index': 1, 'specs': {'width': 450}});
      expect(r.error, isNull);
      items = r.items;
      r = applyPickedEdit(items, {'action': 'update', 'productNo': 'A07', 'index': 2, 'specs': {'width': 600}});
      expect(r.error, isNull);
      final a07s = r.items.where((p) => p.productNo == 'A07').toList();
      expect(a07s.map((p) => '${p.specs['width']}×${p.quantity}'), ['450×1', '600×1']);
      expect(r.respec.single.specs['width'], 600);
    });

    test('實際情況（log 148）：A02 ×2 寬 80，說「第一個 100、第二個 80」→ [100, 80]，不是兩個 80', () {
      const a02x2 = PickedItem('A02', '雙門衣櫃/3抽屜', 2, actual: {'width': 800});
      var items = <PickedItem>[a02x2, a02];
      var r = applyPickedEdit(items, {'action': 'update', 'productNo': 'A02', 'index': 1, 'specs': {'width': 1000}});
      items = r.items;
      expect(items.first.specs['width'], 1000); // 第一個改的排在第一個
      r = applyPickedEdit(items, {'action': 'update', 'productNo': 'A02', 'index': 2, 'specs': {'width': 800}});
      final widths = r.items
          .where((p) => p.productNo == 'A02')
          .expand((p) => List.filled(p.quantity, p.specs['width'] ?? p.actual['width']))
          .toList();
      expect(widths.take(2), [1000, 800]);
    });

    test('指定中間那一個：拆成前、改的、後，順序不變', () {
      const a07 = PickedItem('A07', '單門收納櫃/2抽屜', 3, specs: {'width': 450});
      final r = applyPickedEdit([a07], {'action': 'update', 'productNo': 'A07', 'index': 2, 'specs': {'width': 600}});
      expect(r.items.map((p) => '${p.specs['width']}×${p.quantity}'), ['450×1', '600×1', '450×1']);
    });

    test('只改其中幾個（沒指定第幾個）：帶 quantity 拆出來', () {
      const a07 = PickedItem('A07', '單門收納櫃/2抽屜', 3, specs: {'width': 450});
      final r = applyPickedEdit([a07], {'action': 'update', 'productNo': 'A07', 'quantity': 1, 'specs': {'width': 600}});
      expect(r.items.map((p) => '${p.specs['width']}×${p.quantity}'), ['450×2', '600×1']);
    });

    test('拆出來跟另一項一樣就合併數量', () {
      const b = PickedItem('A01', '單門衣櫃', 1, specs: {'width': 450});
      final r = applyPickedEdit([a01, b], {
        'action': 'update',
        'productNo': 'A01',
        'index': 1,
        'specs': {'width': 450},
      });
      expect(r.items.map((p) => '${p.specs['width']}×${p.quantity}'), ['600×1', '450×2']);
    });

    test('第幾個照個數算（A01 ×2 是第 1、2 個，左牆那個是第 3 個）；超過回錯誤、清單不變', () {
      var r = applyPickedEdit([a01, a01Left], {'action': 'remove', 'productNo': 'A01', 'index': 3});
      expect(r.items.single.wall, isNull); // 刪的是左牆那個
      r = applyPickedEdit([a01, a01Left], {'action': 'remove', 'productNo': 'A01', 'index': 1});
      expect(r.items.map((p) => '${p.wall}×${p.quantity}'), ['null×1', 'left×1']); // 只少一個
      r = applyPickedEdit([a01, a01Left], {'action': 'remove', 'productNo': 'A01'});
      expect(r.items.single.wall, isNull); // 沒指定：刪最後一項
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
