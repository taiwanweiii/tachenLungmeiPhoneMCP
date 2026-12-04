import 'package:curtain_mcp_flutter/services/chat_orchestrator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('pick_product：認得的直接加進已選櫃子', () {
    test('items 一次好幾樣（品名、數量、規格、牆面）', () {
      final adds = ChatOrchestrator.buildPickAdds({
        'items': [
          {'productNo': 'A01', 'name': '單門衣櫃', 'quantity': 2, 'specs': {'width': 600}},
          {'productNo': 'B01', 'name': '書桌', 'wall': '左邊', 'direction': 'L'},
        ],
        'candidates': ['C01', 'C02'],
      });
      expect(adds.map((p) => '${p.productNo} ${p.name} ×${p.quantity}'),
          ['A01 單門衣櫃 ×2', 'B01 書桌 ×1']);
      expect(adds.first.specs, {'width': 600});
      expect(adds.last.specs, {'direction': 'L'}); // 規格放在最外層也接受
      expect(adds.last.wall, 'left');
    });

    test('舊用法：最外層只有一個 productNo；沒給品名就用品號', () {
      final adds = ChatOrchestrator.buildPickAdds({'productNo': 'F07', 'quantity': 0});
      expect(adds.single.productNo, 'F07');
      expect(adds.single.name, 'F07');
      expect(adds.single.quantity, 1);
    });

    test('下單工具的櫃子（AI 沒先加進已選）：params 也算規格；沒品名不重複顯示品號', () {
      final adds = ChatOrchestrator.buildPickAdds({
        'items': [
          {'productNo': 'A01', 'width': 600, 'params': {'doorStyle': 'S1'}},
          {'productNo': 'A02'},
        ],
      });
      expect(adds.first.specs, {'width': 600, 'doorStyle': 'S1'});
      expect(adds.first.label, 'A01 ×1');
      expect(adds.last.label, 'A02 ×1');
    });

    test('只有 candidates 或什麼都沒帶：沒有要直接加的', () {
      expect(ChatOrchestrator.buildPickAdds({'candidates': ['A01', 'A02']}), isEmpty);
      expect(ChatOrchestrator.buildPickAdds({}), isEmpty);
      expect(ChatOrchestrator.buildPickAdds({'items': [{'name': '沒有品號'}]}), isEmpty);
    });
  });
}
