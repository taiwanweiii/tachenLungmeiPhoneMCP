import 'package:flutter/material.dart';

import 'case_edit.dart';
import 'case_wall.dart';

/// 「進入」某個既有案件時，取代已選櫃子區：案件、狀態、可切換的牆面、那面牆的櫃子。
/// - 背景頁讀完之前先列資料庫的品號清單（[rows] 為 null），讀完改列每顆櫃子的規格和價格。
/// - 只有「設計」狀態（[LoadedCase.editable]）可以改：每顆可改規格、複製（＋1）、刪除，下面可新增、存檔、放棄。
///   改了還沒存（[dirty]）會標示出來，存檔前會先給使用者看摘要確認（由聊天頁處理）。
/// - 其他狀態只能查看。
class CasePanel extends StatelessWidget {
  final LoadedCase loaded;
  final int wallIndex;
  final bool enabled;
  final ValueChanged<int> onWall;
  final VoidCallback onOpen;
  final VoidCallback onLeave;

  /// 背景頁讀到的這面牆的櫃子；null＝還沒讀到（先顯示資料庫的清單）
  final List<CaseRow>? rows;
  final num? price;
  final bool loading;
  final String? error;
  final bool dirty;
  final bool busy;

  final ValueChanged<CaseRow>? onEditSpecs;
  final ValueChanged<CaseRow>? onDuplicate;
  final ValueChanged<CaseRow>? onRemove;
  final VoidCallback? onAdd;
  final VoidCallback? onSave;
  final VoidCallback? onDiscard;
  final VoidCallback? onRetry;

  /// 展開／收合（收合時只剩一行：案件、狀態、這面牆、件數、金額）；點標題列切換
  final bool expanded;
  final VoidCallback? onToggle;

  const CasePanel({
    super.key,
    required this.loaded,
    required this.wallIndex,
    required this.onWall,
    required this.onOpen,
    required this.onLeave,
    this.enabled = true,
    this.rows,
    this.price,
    this.loading = false,
    this.error,
    this.dirty = false,
    this.busy = false,
    this.onEditSpecs,
    this.onDuplicate,
    this.onRemove,
    this.onAdd,
    this.onSave,
    this.onDiscard,
    this.onRetry,
    this.expanded = true,
    this.onToggle,
  });

  /// 櫃子清單固定的高度（依螢幕扣掉鍵盤後的高度，介於 96～180），多了在框裡捲，不會把聊天畫面擠掉
  static double listHeight(MediaQueryData mq) =>
      ((mq.size.height - mq.viewInsets.bottom) * 0.2).clamp(96.0, 180.0);

  static String _money(num v) {
    final s = v.round().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final mq = MediaQuery.of(context);
    final listH = listHeight(mq);
    final walls = loaded.walls;
    final wall = walls.isEmpty ? null : walls[wallIndex.clamp(0, walls.length - 1)];
    final canEdit = loaded.editable && enabled && !busy && !loading && error == null;

    // 讀完用網頁的每顆櫃子；還沒讀到用資料庫的清單（品號、品名、數量）
    final list = rows ??
        [
          for (final c in wall?.cabinets ?? const <CaseCabinet>[])
            CaseRow(productNo: c.productNo, title: c.name, quantity: c.quantity),
        ];
    final total = list.fold<int>(0, (s, r) => s + r.quantity);
    // 金額：這面牆（網站算的）＋整張單（資料庫存的櫃子合計＋加購）。只有一面牆就叫「櫃子」
    final priceLabel = walls.length > 1 ? '這面牆' : '櫃子';
    final addOn = loaded.addOnTotal ?? 0;
    final orderTotal = loaded.orderTotal;
    final showOrderLine = orderTotal != null && (addOn > 0 || walls.length > 1);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 6, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 標題列：案件＋客戶＋狀態，右邊「離開」與展開／收合；整條點了切換展開 ──
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onToggle,
                child: Row(children: [
                Icon(Icons.folder_open_outlined, size: 18, color: cs.primary),
                const SizedBox(width: 8),
                Flexible(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                        text: '案件 ${loaded.caseNo}',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      if (loaded.customer.isNotEmpty)
                        TextSpan(
                          text: '・${loaded.customer}',
                          style: TextStyle(fontSize: 13, color: cs.outline),
                        ),
                    ]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (loaded.state.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: loaded.editable ? cs.primaryContainer : cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(loaded.stateLabel,
                        style: TextStyle(
                            fontSize: 11.5,
                            color: loaded.editable ? cs.onPrimaryContainer : cs.onSurfaceVariant)),
                  ),
                ],
                const Spacer(),
                TextButton.icon(
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  onPressed: enabled && !busy ? onLeave : null,
                  icon: const Icon(Icons.logout, size: 16),
                  label: const Text('離開'),
                ),
                if (onToggle != null)
                  Icon(expanded ? Icons.expand_more : Icons.expand_less,
                      size: 22, color: cs.outline),
              ]),
              ),
              // ── 收合：一行摘要（這面牆・件數・金額・有沒有沒存的修改）──
              if (!expanded)
                Padding(
                  padding: const EdgeInsets.fromLTRB(26, 0, 8, 2),
                  child: Text.rich(
                    TextSpan(children: [
                      if (wall != null) TextSpan(text: wall.label),
                      if (total > 0) TextSpan(text: '・共 $total 件'),
                      if (price != null && price! > 0)
                        TextSpan(
                            text: '・$priceLabel NT\$ ${_money(price!)}',
                            style: TextStyle(fontWeight: FontWeight.w700, color: cs.primary)),
                      if (showOrderLine && !dirty)
                        TextSpan(text: '・整張單 NT\$ ${_money(orderTotal)}'),
                      if (dirty)
                        TextSpan(text: '・有修改還沒存', style: TextStyle(color: cs.tertiary)),
                      if (loading) const TextSpan(text: '・讀取中…'),
                    ]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: cs.outline),
                  ),
                ),
              if (expanded) ...[
              // ── 牆面（好幾面才給切換）──
              if (walls.length > 1)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (var i = 0; i < walls.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(walls[i].label),
                          selected: i == wallIndex,
                          onSelected: enabled && !busy ? (_) => onWall(i) : null,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                  ]),
                )
              else if (wall != null)
                Padding(
                  padding: const EdgeInsets.only(left: 26, bottom: 2),
                  child: Text(wall.label, style: TextStyle(fontSize: 13, color: cs.outline)),
                ),
              // ── 狀態：讀取中／出錯／有修改沒存／只能查看 ──
              if (loading || busy)
                _note(cs, Icons.hourglass_top, loading ? '讀取規格與價格中…' : '處理中…', cs.outline)
              else if (error != null)
                Row(children: [
                  Expanded(child: _note(cs, Icons.error_outline, error!, cs.error)),
                  if (onRetry != null)
                    TextButton(onPressed: enabled ? onRetry : null, child: const Text('重試')),
                ])
              else if (dirty)
                _note(cs, Icons.edit_note, '有修改還沒存，說「確定修改」或按存檔', cs.tertiary)
              else if (!loaded.editable && loaded.state.isNotEmpty)
                _note(cs, Icons.lock_outline, '${loaded.stateLabel}狀態只能查看，只有設計狀態可以修改', cs.outline),
              const SizedBox(height: 2),
              // ── 這面牆的櫃子 ──
              SizedBox(
                height: listH,
                child: wall == null
                    ? _empty(cs, '這個案件還沒有牆面')
                    : list.isEmpty
                        ? _empty(cs, '這面牆還沒有櫃子')
                        : ListView(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            children: [for (final r in list) _row(cs, r, canEdit)],
                          ),
              ),
              // ── 加購與整張單（ERP 查單的總金額＝櫃子合計＋加購）──
              if (wall != null && showOrderLine)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 2, 8, 0),
                  child: Text(
                    [
                      if (addOn > 0) '加購 NT\$ ${_money(addOn)}',
                      dirty ? '整張單存檔後更新' : '整張單 NT\$ ${_money(orderTotal)}',
                    ].join('・'),
                    style: TextStyle(fontSize: 12.5, color: cs.outline),
                  ),
                ),
              // ── 底部：件數、價格、動作 ──
              if (wall != null)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 2,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 4, right: 4),
                      child: Text.rich(TextSpan(children: [
                        TextSpan(
                            text: total > 0 ? '共 $total 件' : '',
                            style: TextStyle(fontSize: 12.5, color: cs.outline)),
                        if (price != null && price! > 0) ...[
                          TextSpan(
                              text: '　$priceLabel ',
                              style: TextStyle(fontSize: 12.5, color: cs.outline)),
                          TextSpan(
                              text: 'NT\$ ${_money(price!)}',
                              style: TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w700, color: cs.primary)),
                        ],
                      ])),
                    ),
                    if (loaded.editable && onAdd != null)
                      TextButton.icon(
                        style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                        onPressed: canEdit ? onAdd : null,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('新增'),
                      ),
                    if (dirty && onDiscard != null)
                      TextButton(
                        style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                        onPressed: enabled && !busy ? onDiscard : null,
                        child: const Text('放棄'),
                      ),
                    if (dirty && onSave != null)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            minimumSize: const Size(0, 36)),
                        onPressed: enabled && !busy ? onSave : null,
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: const Text('存檔'),
                      ),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact, minimumSize: const Size(0, 36)),
                      onPressed: enabled && !busy ? onOpen : null,
                      icon: const Icon(Icons.view_in_ar_outlined, size: 18),
                      label: const Text('看畫面'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _note(ColorScheme cs, IconData icon, String text, Color color) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
        child: Row(children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: TextStyle(fontSize: 12.5, color: color))),
        ]),
      );

  Widget _empty(ColorScheme cs, String text) => Padding(
        padding: const EdgeInsets.all(8),
        child: Text(text, style: TextStyle(color: cs.outline)),
      );

  Widget _row(ColorScheme cs, CaseRow r, bool canEdit) {
    final editableRow = canEdit && r.uuid != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 3, 0, 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          margin: const EdgeInsets.only(top: 1),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: cs.secondaryContainer,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(r.productNo,
              style: TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w600, color: cs.onSecondaryContainer)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14)),
            if (r.specText.isNotEmpty)
              Text(r.specText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: cs.outline)),
          ]),
        ),
        if (editableRow) ...[
          _icon(Icons.tune, '改規格', () => onEditSpecs?.call(r), onEditSpecs != null),
          _icon(Icons.add_circle_outline, '再加一個', () => onDuplicate?.call(r), onDuplicate != null),
          _icon(Icons.delete_outline, '刪除', () => onRemove?.call(r), onRemove != null),
        ] else
          Padding(
            padding: const EdgeInsets.only(right: 8, top: 1),
            child: Text('×${r.quantity}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ),
      ]),
    );
  }

  Widget _icon(IconData icon, String tip, VoidCallback onTap, bool on) => IconButton(
        tooltip: tip,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        iconSize: 20,
        onPressed: on ? onTap : null,
        icon: Icon(icon),
      );
}
