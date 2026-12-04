import 'package:curtain_mcp_flutter/features/cabinet/case_panel.dart';
import 'package:curtain_mcp_flutter/features/cabinet/case_wall.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('新案件的暫時編號：NEW- 加四位數', () {
    expect(newCaseTempNo(1), 'NEW-0001');
    expect(newCaseTempNo(23), 'NEW-0023');
    expect(newCaseTempNo(12345), 'NEW-12345');
  });

  group('查到一張單：解析案件、客戶、各牆面的櫃子', () {
    test('有 [case-walls]', () {
      const text = '## 龍美系統櫃清單（共 1 筆）\n…\n'
          '[case-walls] {"caseNo":"2612006","customer":"\\u5C0F\\u660E","walls":['
          '{"roomId":"A","roomName":"主臥","closetId":"1","closetName":"牆面1",'
          '"cabinets":[{"productNo":"A02","name":"雙門衣櫃/3抽屜","quantity":1},{"productNo":"F07","name":"轉角桌","quantity":2}]},'
          '{"roomId":"B","roomName":"女兒房","closetId":"1","closetName":"衣櫃牆","cabinets":[]}]}';
      final c = LoadedCase.parse(text)!;
      expect(c.caseNo, '2612006');
      expect(c.customer, '小明');
      expect(c.walls.map((w) => w.label), ['主臥／牆面1', '女兒房／衣櫃牆']);
      expect(c.walls.first.cabinets, const [
        CaseCabinet(productNo: 'A02', name: '雙門衣櫃/3抽屜', quantity: 1),
        CaseCabinet(productNo: 'F07', name: '轉角桌', quantity: 2),
      ]);
      expect(c.walls.last.cabinets, isEmpty);
      expect(c.cabinetsTotal, isNull); // 舊版伺服器沒給金額
    });

    test('有金額：櫃子合計、加購、整張單', () {
      final c = LoadedCase.parse('[case-walls] {"caseNo":"2612002","state":"design",'
          '"cabinetsTotal":101009,"addOnTotal":31800.00,"walls":[]}')!;
      expect(c.cabinetsTotal, 101009);
      expect(c.addOnTotal, 31800);
      expect(c.orderTotal, 132809);
    });

    test('查到好幾張（沒有標記）、或格式壞掉：不進入案件', () {
      expect(LoadedCase.parse('## 龍美系統櫃清單（共 3 筆）'), isNull);
      expect(LoadedCase.parse('[case-walls] {"walls":[]}'), isNull); // 沒有案號
      expect(LoadedCase.parse('[case-walls] 壞掉'), isNull);
    });
  });

  group('案件面板（唯讀）', () {
    const loaded = LoadedCase(caseNo: '2612006', customer: '小明', walls: [
      CaseWall(roomId: 'A', roomName: '主臥', closetId: '1', closetName: '牆面1', cabinets: [
        CaseCabinet(productNo: 'A02', name: '雙門衣櫃/3抽屜', quantity: 1),
        CaseCabinet(productNo: 'F07', name: '轉角桌', quantity: 2),
      ]),
      CaseWall(roomId: 'B', roomName: '女兒房', closetId: '1', closetName: '衣櫃牆'),
    ]);

    Future<void> pump(WidgetTester tester, Widget w) =>
        tester.pumpWidget(MaterialApp(home: Scaffold(body: w)));

    testWidgets('顯示案件、客戶、這面牆的櫃子與件數；切牆、看畫面、離開都會回呼', (tester) async {
      int? wall;
      var opened = 0, left = 0;
      await pump(
          tester,
          CasePanel(
            loaded: loaded,
            wallIndex: 0,
            onWall: (i) => wall = i,
            onOpen: () => opened++,
            onLeave: () => left++,
          ));
      expect(find.textContaining('案件 2612006'), findsOneWidget);
      expect(find.textContaining('小明'), findsOneWidget);
      expect(find.text('A02'), findsOneWidget);
      expect(find.text('×2'), findsOneWidget);
      expect(find.text('共 3 件'), findsOneWidget);

      await tester.tap(find.text('女兒房／衣櫃牆'));
      expect(wall, 1);
      await tester.tap(find.text('看畫面'));
      expect(opened, 1);
      await tester.tap(find.text('離開'));
      expect(left, 1);
    });

    testWidgets('這面牆沒有櫃子', (tester) async {
      await pump(
          tester,
          CasePanel(
            loaded: loaded,
            wallIndex: 1,
            onWall: (_) {},
            onOpen: () {},
            onLeave: () {},
          ));
      expect(find.text('這面牆還沒有櫃子'), findsOneWidget);
    });
  });
}
