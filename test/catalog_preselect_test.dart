import 'package:curtain_mcp_flutter/features/cabinet/cabinet_sync.dart';
import 'package:curtain_mcp_flutter/features/cabinet/cabinet_web_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('按「目錄」帶入已選的櫃子，加入後整份取代', () {
    const a01 = PickedItem('A01', '單門衣櫃', 2,
        specs: {'width': 600}, actual: {'width': 600, 'direction': 'L'});
    const a011 = PickedItem('A01-1', '吊衣櫃', 1, wall: 'left');

    test('品號只出現一次的帶進目錄（數量、規格、牆面），沒有要保留的', () {
      final r = catalogPreselect([a01, a011]);
      expect(r.kept, isEmpty);
      expect(r.items, [
        {'productNo': 'A01', 'quantity': 2, 'specs': {'width': 600}},
        {'productNo': 'A01-1', 'quantity': 1, 'specs': <String, dynamic>{}, 'wall': 'left'},
      ]);
    });

    test('同品號分成好幾項（不同牆）的不帶進去、原樣保留', () {
      const back = PickedItem('F07', 'F07', 1);
      const right = PickedItem('F07', 'F07', 1, wall: 'right');
      final r = catalogPreselect([a01, back, right]);
      expect(r.items.map((e) => e['productNo']), ['A01']);
      expect(r.kept, [back, right]);
    });

    test('沒改的沿用原本那一項（核對過的值不掉），改數量只換數量', () {
      final out = applyCatalogResult(before: [a01, a011], kept: const [], result: const [
        PickedItem('A01', '單門衣櫃', 3, specs: {'width': 600}),
        PickedItem('A01-1', '吊衣櫃', 1, wall: 'left'),
      ]);
      expect(out.map((p) => '${p.productNo}×${p.quantity}'), ['A01×3', 'A01-1×1']);
      expect(out.first.verified, isTrue);
      expect(out.first.actual['direction'], 'L');
    });

    test('在目錄刪掉的就不見、新加的接在後面；改了規格的換成新的（要重算）', () {
      final out = applyCatalogResult(before: [a01, a011], kept: const [], result: const [
        PickedItem('A01', '單門衣櫃', 2, specs: {'width': 450}),
        PickedItem('B02', 'B02', 1),
      ]);
      expect(out.map((p) => p.productNo), ['A01', 'B02']);
      expect(out.first.verified, isFalse);
      expect(out.first.specs['width'], 450);
    });

    test('保留的跟目錄新加的同品號同規格同牆：合併數量', () {
      const back = PickedItem('F07', 'F07', 1);
      const right = PickedItem('F07', 'F07', 1, wall: 'right');
      final out = applyCatalogResult(before: [back, right], kept: [back, right], result: const [
        PickedItem('F07', 'F07', 2),
      ]);
      expect(out.map((p) => '${p.productNo}${p.wall ?? ''}×${p.quantity}'), ['F07×3', 'F07right×1']);
    });
  });
}
