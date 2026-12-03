/// 既有案件裡的一面牆（櫃組）：空間代碼／名稱＋牆面代碼／名稱。
/// MCP 的 open_config_view 帶 caseNo 時回傳這份清單，沒指定牆面又有好幾面時讓使用者選。
class CaseWall {
  final String roomId;
  final String roomName;
  final String closetId;
  final String closetName;

  const CaseWall({
    required this.roomId,
    required this.roomName,
    required this.closetId,
    required this.closetName,
  });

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
