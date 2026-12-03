import 'cabinet_sync.dart';

/// 修改既有案件的櫃子用到的純邏輯（不碰網頁，方便測試）。

/// 規格 { 規格名稱: 值 } → 配置頁 addCabinet／updateCabinet 的參數：
/// 常用的幾個放最外層（width／height／depth／direction／marginB），其他放 params。
Map<String, dynamic> specsToPatch(Map<String, dynamic> specs) {
  const top = {'width', 'height', 'depth', 'direction', 'marginB'};
  final out = <String, dynamic>{};
  final params = <String, dynamic>{};
  specs.forEach((k, v) {
    if (v == null) return;
    if (top.contains(k)) {
      out[k] = v;
    } else {
      params[k] = v;
    }
  });
  if (params.isNotEmpty) out['params'] = params;
  return out;
}

/// 這面牆上第 [index] 顆（從 1 開始）品號是 [productNo] 的櫃子；沒給 index 取最後一顆。找不到回 null。
ConfigCabinet? findCaseCabinet(List<ConfigCabinet> cabinets, String productNo, {int? index}) {
  final no = productNo.trim().toUpperCase();
  final same = cabinets.where((c) => c.productNo.trim().toUpperCase() == no).toList();
  if (same.isEmpty) return null;
  if (index == null) return same.last;
  return index >= 1 && index <= same.length ? same[index - 1] : null;
}

/// 面板上的一列：網頁讀到的一顆櫃子（有 uuid 才能改），或還在讀取時用資料庫的品號清單（沒有 uuid）
class CaseRow {
  final String? uuid;
  final String productNo;
  final String title;
  final String specText;
  final int quantity;

  const CaseRow({
    this.uuid,
    required this.productNo,
    required this.title,
    this.specText = '',
    this.quantity = 1,
  });

  /// 網頁的櫃子：一顆一列，帶規格文字
  factory CaseRow.fromConfig(ConfigCabinet c) => CaseRow(
        uuid: c.uuid,
        productNo: c.productNo,
        title: c.title,
        specText: actualText(c, actualSpecs(c)),
      );
}
