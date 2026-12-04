import 'package:curtain_mcp_flutter/models/reasoning_trace.dart';
import 'package:curtain_mcp_flutter/services/debug_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(DebugLog.resetForTest);

  test('一段對話、一回合：MCP 請求帶的 header；清除對話換新的一段', () {
    final s1 = DebugLog.sessionId;
    expect(DebugLog.headers()['X-App-Session'], s1);
    expect(DebugLog.headers().containsKey('X-App-Turn'), isFalse);
    final t = DebugLog.newTurn();
    expect(DebugLog.headers()['X-App-Turn'], t);
    DebugLog.model = 'gpt 模型';
    expect(DebugLog.headers()['X-App-Model'], 'gpt ??'); // header 只能放 ASCII
    DebugLog.newSession();
    expect(DebugLog.sessionId, isNot(s1));
    expect(DebugLog.turnId, isNull);
  });

  test('先記在記憶體，flush 一次送出；送不出去就丟掉、不丟例外', () async {
    final sent = <List<Map<String, dynamic>>>[];
    DebugLog.sender = (e) async => sent.add(e);
    DebugLog.add('user_message', summary: '我要一個 A01', payload: {'message': '我要一個 A01'});
    DebugLog.add('ai_response', summary: 'x' * 600, durationMs: 1200, caseNo: '', isError: true);
    expect(DebugLog.pendingForTest.length, 2);
    await DebugLog.flush();
    expect(sent.single.length, 2);
    expect(sent.single.first['payload'], '{"message":"我要一個 A01"}');
    expect((sent.single.last['summary'] as String).length, 498); // 摘要截到 500 字內
    expect(sent.single.last.containsKey('caseNo'), isFalse); // 空案號不送
    expect(sent.single.last['isError'], isTrue);
    expect(DebugLog.pendingForTest, isEmpty);

    DebugLog.sender = (_) async => throw Exception('MCP 連不上');
    DebugLog.add('app_action', summary: 'y');
    await DebugLog.flush(); // 不會丟出例外
    expect(DebugLog.pendingForTest, isEmpty);
  });

  test('推理過程整理成可以存的格式', () {
    final t = ReasoningTrace()
      ..rounds = 2
      ..add(TraceKind.input, '收到訊息', detail: '我要一個 A01')
      ..add(TraceKind.toolCall, '呼叫 pick_product');
    final j = DebugLog.traceJson(t);
    expect(j['rounds'], 2);
    expect((j['steps'] as List).first['kind'], 'input');
    expect((j['steps'] as List).first['detail'], '我要一個 A01');
    expect((j['steps'] as List).last.containsKey('detail'), isFalse);
  });
}
