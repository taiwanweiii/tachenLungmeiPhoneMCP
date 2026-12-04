import 'dart:convert';

/// 還沒建單的新案件在畫面上的暫時編號（NEW-0001、NEW-0002…）。只用來標示，不送給 AI、不寫資料庫；
/// 建單後才有正式案號。
String newCaseTempNo(int seq) => 'NEW-${seq.toString().padLeft(4, '0')}';

/// 管制點代碼 → 中文（跟 MCP 一樣）
String caseStateLabel(String state) => switch (state.toLowerCase()) {
      'design' => '設計',
      'review' => '詢單',
      'product' => '生產',
      'completed' => '完工',
      'closed' => '結案',
      '' => '未知',
      _ => state,
    };

/// 既有案件某面牆上（資料庫裡）的一種櫃子
class CaseCabinet {
  final String productNo;
  final String name;
  final int quantity;

  const CaseCabinet({required this.productNo, required this.name, required this.quantity});

  @override
  bool operator ==(Object o) =>
      o is CaseCabinet && o.productNo == productNo && o.name == name && o.quantity == quantity;

  @override
  int get hashCode => Object.hash(productNo, name, quantity);
}

/// 既有案件裡的一面牆（櫃組）：空間代碼／名稱＋牆面代碼／名稱，以及牆上目前的櫃子。
/// MCP 的 open_config_view 帶 caseNo 時回傳這份清單，沒指定牆面又有好幾面時讓使用者選。
class CaseWall {
  final String roomId;
  final String roomName;
  final String closetId;
  final String closetName;
  final List<CaseCabinet> cabinets;

  const CaseWall({
    required this.roomId,
    required this.roomName,
    required this.closetId,
    required this.closetName,
    this.cabinets = const [],
  });

  /// 給人看的「主臥／牆面1」
  String get label =>
      '${roomName.isEmpty ? '空間 $roomId' : roomName}／${closetName.isEmpty ? '牆面 $closetId' : closetName}';

  /// 同一面牆（只比代碼）
  bool samePlace(CaseWall o) => o.roomId == roomId && o.closetId == closetId;

  @override
  bool operator ==(Object o) =>
      o is CaseWall &&
      o.roomId == roomId &&
      o.roomName == roomName &&
      o.closetId == closetId &&
      o.closetName == closetName;

  @override
  int get hashCode => Object.hash(roomId, roomName, closetId, closetName);

  @override
  String toString() => '$roomId/$closetId（$roomName／$closetName）';
}

/// 「進入」的既有案件：查到剛好一張單（或打開某個案件的畫面）時，下方改顯示這個案件各牆面的櫃子，
/// 直到使用者離開這個案件
class LoadedCase {
  final String caseNo;
  final String customer;
  final List<CaseWall> walls;

  /// 管制點（design／review／product／completed／closed…）；空字串＝不知道（舊版伺服器）
  final String state;

  /// 資料庫存的整張單櫃子合計（含稅，跟網站顯示一樣）與加購合計；舊版伺服器沒有就是 null。
  /// ERP 查單的「總金額」＝兩個加起來
  final num? cabinetsTotal;
  final num? addOnTotal;
  num? get orderTotal =>
      cabinetsTotal == null && addOnTotal == null ? null : (cabinetsTotal ?? 0) + (addOnTotal ?? 0);

  const LoadedCase({
    required this.caseNo,
    this.customer = '',
    this.walls = const [],
    this.state = '',
    this.cabinetsTotal,
    this.addOnTotal,
  });

  /// 只有「設計」狀態的單可以改；其他狀態只能查看（狀態本身也不能改）
  bool get editable => state.toLowerCase() == 'design';

  String get stateLabel => caseStateLabel(state);

  /// 從 MCP 工具結果的最後一行取出：
  /// `[case-walls] {"caseNo":"…","customer":"…","walls":[{roomId,roomName,closetId,closetName,cabinets:[…]}…]}`。
  /// 沒有這一行（舊版伺服器、查到不只一張）或格式壞掉回傳 null。
  static LoadedCase? parse(String text) {
    const tag = '[case-walls]';
    final i = text.lastIndexOf(tag);
    if (i < 0) return null;
    try {
      final data = jsonDecode(text.substring(i + tag.length).trim());
      if (data is! Map) return null;
      final caseNo = '${data['caseNo'] ?? ''}'.trim();
      final raw = data['walls'];
      if (caseNo.isEmpty || raw is! List) return null;
      return LoadedCase(
        caseNo: caseNo,
        customer: '${data['customer'] ?? ''}'.trim(),
        state: '${data['state'] ?? ''}'.trim(),
        cabinetsTotal: data['cabinetsTotal'] is num ? data['cabinetsTotal'] as num : null,
        addOnTotal: data['addOnTotal'] is num ? data['addOnTotal'] as num : null,
        walls: [
          for (final w in raw)
            if (w is Map &&
                '${w['roomId'] ?? ''}'.isNotEmpty &&
                '${w['closetId'] ?? ''}'.isNotEmpty)
              CaseWall(
                roomId: '${w['roomId']}',
                roomName: '${w['roomName'] ?? ''}',
                closetId: '${w['closetId']}',
                closetName: '${w['closetName'] ?? ''}',
                cabinets: [
                  if (w['cabinets'] is List)
                    for (final c in w['cabinets'] as List)
                      if (c is Map && '${c['productNo'] ?? ''}'.isNotEmpty)
                        CaseCabinet(
                          productNo: '${c['productNo']}',
                          name: '${c['name'] ?? ''}',
                          quantity: (c['quantity'] as num?)?.toInt() ?? 1,
                        ),
                ],
              ),
        ],
      );
    } catch (_) {
      return null;
    }
  }
}
