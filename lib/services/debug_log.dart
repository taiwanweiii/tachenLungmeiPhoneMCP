import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/reasoning_trace.dart';

/// 除錯紀錄：之後 debug 時知道「什麼情況觸發了哪個 MCP 工具、使用者說了什麼、App 送了什麼給 AI、AI 為什麼這樣回」。
///
/// - 寫進 LMF_Practice 的 dbo.App_debug_log（由 MCP 代寫；App 不直接連資料庫）。
/// - 一段對話一個 [sessionId]（清除對話後換新的），一回合一個 [turnId]（使用者說一句 → AI 回完）。
/// - MCP 的每次工具呼叫會帶 header（[headers]），MCP 那邊記的工具紀錄也會串到同一段對話、同一回合。
/// - App 這邊的紀錄先放在記憶體，一回合結束（或 App 做了重要動作）時一次送給 MCP；
///   送不出去就丟掉，絕不影響正常流程。
class DebugLog {
  DebugLog._();

  static String sessionId = _newId();
  static String? turnId;
  static String appVersion = '1.0.0';
  static String? model;

  /// 實際送出（MCP 的 app_debug_log 工具），由 ChatOrchestrator 設定
  static Future<void> Function(List<Map<String, dynamic>> entries)? sender;

  static final List<Map<String, dynamic>> _pending = [];

  static String _newId() {
    final r = Random();
    final t = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    return '$t-${r.nextInt(1 << 32).toRadixString(36)}';
  }

  /// 清除對話：換一段新的
  static void newSession() {
    sessionId = _newId();
    turnId = null;
  }

  /// 使用者送出一句：開始新的一回合
  static String newTurn() => turnId = _newId();

  /// MCP 請求要帶的 header：讓 MCP 記的工具紀錄串到同一段對話、同一回合
  static Map<String, String> headers() => {
        'X-App-Session': sessionId,
        if (turnId != null) 'X-App-Turn': turnId!,
        'X-App-Version': appVersion,
        if (model != null) 'X-App-Model': _ascii(model!),
      };

  /// header 只能放 ASCII
  static String _ascii(String s) => s.replaceAll(RegExp(r'[^\x20-\x7E]'), '?');

  /// 記一筆（先放記憶體）。[payload] 不是字串就轉成 JSON
  static void add(
    String eventType, {
    String? summary,
    Object? payload,
    String? toolName,
    String? caseNo,
    int? durationMs,
    bool isError = false,
  }) {
    String? p;
    if (payload is String) {
      p = payload;
    } else if (payload != null) {
      try {
        p = jsonEncode(payload);
      } catch (_) {
        p = '$payload';
      }
    }
    _pending.add({
      'eventType': eventType,
      if (summary != null) 'summary': summary.length > 500 ? '${summary.substring(0, 497)}…' : summary,
      if (p != null) 'payload': p,
      if (toolName != null) 'toolName': toolName,
      if (caseNo != null && caseNo.isNotEmpty) 'caseNo': caseNo,
      if (durationMs != null) 'durationMs': durationMs,
      if (isError) 'isError': true,
    });
    // 送不出去時不要無限累積
    if (_pending.length > 300) _pending.removeRange(0, _pending.length - 300);
  }

  /// App 的動作（加進已選、進入案件、存檔…）：記一筆並馬上送
  static void appAction(String summary, {Object? payload, String? caseNo, bool isError = false}) {
    add(isError ? 'error' : 'app_action',
        summary: summary, payload: payload, caseNo: caseNo, isError: isError);
    flush();
  }

  /// 推理過程整理成可以存的格式
  static Map<String, dynamic> traceJson(ReasoningTrace t) => {
        'rounds': t.rounds,
        'toolsCalled': t.toolsCalled,
        'totalMs': t.total.inMilliseconds,
        'steps': [
          for (final s in t.steps)
            {
              'ms': s.elapsed.inMilliseconds,
              'kind': s.kind.name,
              'title': s.title,
              if (s.detail != null) 'detail': s.detail,
            },
        ],
      };

  /// 把累積的送出去（不等、失敗就丟）
  static Future<void> flush() async {
    final send = sender;
    if (send == null || _pending.isEmpty) return;
    final batch = List<Map<String, dynamic>>.of(_pending);
    _pending.clear();
    try {
      await send(batch);
    } catch (e) {
      debugPrint('📝 除錯紀錄送不出去（不影響使用）：$e');
    }
  }

  @visibleForTesting
  static List<Map<String, dynamic>> get pendingForTest => List.unmodifiable(_pending);

  @visibleForTesting
  static void resetForTest() {
    _pending.clear();
    sender = null;
    newSession();
  }
}
