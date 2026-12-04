import 'package:curtain_mcp_flutter/features/cabinet/cabinet_sync.dart';
import 'package:curtain_mcp_flutter/features/cabinet/case_edit.dart';
import 'package:curtain_mcp_flutter/features/cabinet/case_panel.dart';
import 'package:curtain_mcp_flutter/features/cabinet/case_wall.dart';
import 'package:curtain_mcp_flutter/services/chat_orchestrator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ConfigCabinet cab(String uuid, String no) => ConfigCabinet(
      uuid: uuid,
      productNo: no,
      title: no,
      dims: const {},
      props: const {},
      labels: const {},
      types: const {},
      optionLabels: const {},
    );

void main() {
  group('修改案件櫃子的純邏輯', () {
    test('規格轉成配置頁的參數：常用的放外層，其他放 params', () {
      expect(specsToPatch({'width': 600, 'direction': 'L', 'doorStyle': 'S1', 'x': null}), {
        'width': 600,
        'direction': 'L',
        'params': {'doorStyle': 'S1'},
      });
      expect(specsToPatch({}), isEmpty);
    });

    test('找這面牆第幾顆某品號（大小寫不分）；沒給第幾顆取最後一顆', () {
      final cabs = [cab('u1', 'A01'), cab('u2', 'B01'), cab('u3', 'a01')];
      expect(findCaseCabinet(cabs, 'A01')?.uuid, 'u3');
      expect(findCaseCabinet(cabs, 'A01', index: 1)?.uuid, 'u1');
      expect(findCaseCabinet(cabs, 'A01', index: 3), isNull);
      expect(findCaseCabinet(cabs, 'C01'), isNull);
    });

    test('AI 的 edit_case_cabinets 參數', () {
      expect(
          ChatOrchestrator.parseCaseEdit({
            'caseNo': '2612 006',
            'action': 'Update',
            'productNo': 'A01',
            'index': 2,
            'width': 450,
          }),
          {
            'caseNo': '2612006',
            'action': 'update',
            'productNo': 'A01',
            'index': 2,
            'specs': {'width': 450},
          });
      expect(ChatOrchestrator.parseCaseEdit({'caseNo': '1', 'action': 'save'}),
          {'caseNo': '1', 'action': 'save'});
      expect(ChatOrchestrator.parseCaseEdit({'action': 'remove'}), isNull); // 缺品號
      expect(ChatOrchestrator.parseCaseEdit({'action': 'rename', 'productNo': 'A01'}), isNull);
    });

    test('案件狀態：只有設計可以改', () {
      expect(const LoadedCase(caseNo: '1', state: 'design').editable, isTrue);
      expect(const LoadedCase(caseNo: '1', state: 'product').editable, isFalse);
      expect(const LoadedCase(caseNo: '1').editable, isFalse);
      expect(const LoadedCase(caseNo: '1', state: 'product').stateLabel, '生產');
    });
  });

  group('案件面板：設計狀態可以改、其他只能查看', () {
    const wall = CaseWall(roomId: 'A', roomName: '主臥', closetId: '1', closetName: '牆面1');
    const rows = [
      CaseRow(uuid: 'u1', productNo: 'A02', title: '雙門衣櫃', specText: '寬度 100公分'),
    ];

    Future<void> pump(WidgetTester t, Widget w) =>
        t.pumpWidget(MaterialApp(home: Scaffold(body: w)));

    testWidgets('設計：每顆有改規格／再加一個／刪除；有修改時有存檔、放棄', (tester) async {
      var removed = '', saved = 0;
      await pump(
          tester,
          CasePanel(
            loaded: const LoadedCase(caseNo: '2612006', state: 'design', walls: [wall]),
            wallIndex: 0,
            rows: rows,
            price: 27729,
            dirty: true,
            onWall: (_) {},
            onOpen: () {},
            onLeave: () {},
            onEditSpecs: (_) {},
            onDuplicate: (_) {},
            onRemove: (r) => removed = r.uuid!,
            onAdd: () {},
            onSave: () => saved++,
            onDiscard: () {},
          ));
      expect(find.text('設計'), findsOneWidget);
      expect(find.text('寬度 100公分'), findsOneWidget);
      expect(find.textContaining('27,729'), findsOneWidget);
      expect(find.textContaining('有修改還沒存'), findsOneWidget);
      await tester.tap(find.byTooltip('刪除'));
      expect(removed, 'u1');
      await tester.tap(find.text('存檔'));
      expect(saved, 1);
      expect(find.text('放棄'), findsOneWidget);
      expect(find.text('新增'), findsOneWidget);
    });

    testWidgets('生產：只能查看（沒有修改按鈕，顯示提示）', (tester) async {
      await pump(
          tester,
          CasePanel(
            loaded: const LoadedCase(caseNo: '2612006', state: 'product', walls: [wall]),
            wallIndex: 0,
            rows: rows,
            onWall: (_) {},
            onOpen: () {},
            onLeave: () {},
            onEditSpecs: (_) {},
            onDuplicate: (_) {},
            onRemove: (_) {},
            onAdd: () {},
            onSave: () {},
          ));
      expect(find.textContaining('只能查看'), findsOneWidget);
      expect(find.byTooltip('刪除'), findsNothing);
      expect(find.text('新增'), findsNothing);
      expect(find.text('存檔'), findsNothing);
      expect(find.text('×1'), findsOneWidget);
    });

    testWidgets('收合：只剩一行摘要（牆・件數・金額・沒存），點標題列切換', (tester) async {
      var toggled = 0;
      await pump(
          tester,
          CasePanel(
            loaded: const LoadedCase(caseNo: '2612006', state: 'design', walls: [wall]),
            wallIndex: 0,
            rows: rows,
            price: 27729,
            dirty: true,
            expanded: false,
            onToggle: () => toggled++,
            onWall: (_) {},
            onOpen: () {},
            onLeave: () {},
            onRemove: (_) {},
            onSave: () {},
          ));
      expect(find.textContaining('主臥／牆面1・共 1 件・櫃子 NT\$ 27,729・有修改還沒存'), findsOneWidget);
      expect(find.text('看畫面'), findsNothing);
      expect(find.byTooltip('刪除'), findsNothing);
      await tester.tap(find.textContaining('案件 2612006'));
      expect(toggled, 1);
    });

    testWidgets('金額：櫃子／加購／整張單分開顯示；有修改時整張單等存檔後更新', (tester) async {
      Widget panel({bool dirty = false, bool expanded = true}) => CasePanel(
            loaded: const LoadedCase(
                caseNo: '2612002', state: 'design', walls: [wall], cabinetsTotal: 101009, addOnTotal: 31800),
            wallIndex: 0,
            rows: rows,
            price: 101009,
            dirty: dirty,
            expanded: expanded,
            onToggle: () {},
            onWall: (_) {},
            onOpen: () {},
            onLeave: () {},
          );
      await pump(tester, panel());
      expect(find.textContaining('櫃子'), findsWidgets);
      expect(find.text('加購 NT\$ 31,800・整張單 NT\$ 132,809'), findsOneWidget);

      await pump(tester, panel(dirty: true));
      expect(find.text('加購 NT\$ 31,800・整張單存檔後更新'), findsOneWidget);

      await pump(tester, panel(expanded: false));
      expect(find.textContaining('櫃子 NT\$ 101,009・整張單 NT\$ 132,809'), findsOneWidget);
    });

    testWidgets('展開：櫃子清單是固定高度，櫃子多了在框裡捲', (tester) async {
      final many = [
        for (var i = 0; i < 20; i++)
          CaseRow(uuid: 'u$i', productNo: 'A0$i', title: '櫃子 $i'),
      ];
      await pump(
          tester,
          CasePanel(
            loaded: const LoadedCase(caseNo: '2612006', state: 'design', walls: [wall]),
            wallIndex: 0,
            rows: many,
            onWall: (_) {},
            onOpen: () {},
            onLeave: () {},
          ));
      final list = tester.getSize(find.byType(ListView));
      final mq = MediaQuery.of(tester.element(find.byType(CasePanel)));
      expect(list.height, CasePanel.listHeight(mq));
      expect(list.height, lessThanOrEqualTo(180));
    });

    testWidgets('還在讀網頁：先列資料庫的清單、顯示讀取中，不能改', (tester) async {
      await pump(
          tester,
          CasePanel(
            loaded: const LoadedCase(caseNo: '2612006', state: 'design', walls: [
              CaseWall(roomId: 'A', roomName: '主臥', closetId: '1', closetName: '牆面1', cabinets: [
                CaseCabinet(productNo: 'A02', name: '雙門衣櫃', quantity: 2),
              ]),
            ]),
            wallIndex: 0,
            loading: true,
            onWall: (_) {},
            onOpen: () {},
            onLeave: () {},
            onRemove: (_) {},
          ));
      expect(find.text('讀取規格與價格中…'), findsOneWidget);
      expect(find.text('×2'), findsOneWidget);
      expect(find.byTooltip('刪除'), findsNothing);
    });
  });
}
