import 'package:curtain_mcp_flutter/features/cabinet/case_wall.dart';
import 'package:curtain_mcp_flutter/features/cabinet/case_wall_picker.dart';
import 'package:curtain_mcp_flutter/services/chat_orchestrator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('解析 open_config_view 回傳的案件牆面清單', () {
    test('有標記：照順序取出每面牆', () {
      const text = '案件 2612006 有 3 面牆，App 會跳出選單…\n'
          '[case-walls] {"caseNo":"2612006","walls":['
          '{"roomId":"A","roomName":"\\u4e3b\\u81e5","closetId":"1","closetName":"牆面1"},'
          '{"roomId":"A","roomName":"主臥","closetId":"2","closetName":"牆面2"},'
          '{"roomId":"B","roomName":"女兒房","closetId":"1","closetName":"衣櫃牆"}]}';
      final walls = ChatOrchestrator.parseCaseWalls(text);
      expect(walls.map((w) => '${w.roomId}/${w.closetId}'), ['A/1', 'A/2', 'B/1']);
      expect(walls.first.roomName, '主臥');
      expect(walls.last.closetName, '衣櫃牆');
    });

    test('舊版伺服器沒有標記、或格式壞掉：空清單', () {
      expect(ChatOrchestrator.parseCaseWalls('已在使用者的畫面打開系統櫃配置'), isEmpty);
      expect(ChatOrchestrator.parseCaseWalls('[case-walls] {壞掉'), isEmpty);
    });
  });

  group('選擇空間／牆面的選單', () {
    const walls = [
      CaseWall(roomId: 'A', roomName: '主臥', closetId: '1', closetName: '牆面1'),
      CaseWall(roomId: 'A', roomName: '主臥', closetId: '2', closetName: '牆面2'),
      CaseWall(roomId: 'B', roomName: '女兒房', closetId: '1', closetName: '衣櫃牆'),
    ];

    testWidgets('依空間分組、剛建立的那面有標示；點了回傳那面牆', (tester) async {
      Future<CaseWall?>? result;
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (ctx) => TextButton(
            onPressed: () => result = showCaseWallPicker(ctx,
                caseNo: '2612006', walls: walls, current: walls[1]),
            child: const Text('開'),
          ),
        ),
      ));
      await tester.tap(find.text('開'));
      await tester.pumpAndSettle();

      expect(find.text('案件 2612006'), findsOneWidget);
      expect(find.text('主臥（A）'), findsOneWidget);
      expect(find.text('女兒房（B）'), findsOneWidget);
      expect(find.text('剛建立'), findsOneWidget);

      await tester.tap(find.text('衣櫃牆'));
      await tester.pumpAndSettle();
      expect(await result, walls[2]);
    });

    testWidgets('按關閉：回傳 null（不開畫面）', (tester) async {
      Future<CaseWall?>? result;
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (ctx) => TextButton(
            onPressed: () =>
                result = showCaseWallPicker(ctx, caseNo: '2612006', walls: walls),
            child: const Text('開'),
          ),
        ),
      ));
      await tester.tap(find.text('開'));
      await tester.pumpAndSettle();
      expect(find.text('剛建立'), findsNothing);
      await tester.tap(find.byTooltip('關閉'));
      await tester.pumpAndSettle();
      expect(await result, isNull);
    });
  });
}
