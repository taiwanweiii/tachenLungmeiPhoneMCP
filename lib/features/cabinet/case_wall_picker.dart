import 'package:flutter/material.dart';

import 'case_wall.dart';

/// 選擇要看既有案件的哪個空間、哪面牆（AI 要打開某張單、使用者沒說空間牆面，而案件有好幾面牆時）。
/// 依空間分組，每面牆一顆大按鈕；[current] 是剛建立的那面牆（標「剛建立」）。
/// 選了回傳那面牆，關掉回傳 null。
Future<CaseWall?> showCaseWallPicker(
  BuildContext context, {
  required String caseNo,
  required List<CaseWall> walls,
  CaseWall? current,
}) {
  return showModalBottomSheet<CaseWall>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => _CaseWallSheet(caseNo: caseNo, walls: walls, current: current),
  );
}

class _CaseWallSheet extends StatelessWidget {
  final String caseNo;
  final List<CaseWall> walls;
  final CaseWall? current;

  const _CaseWallSheet({required this.caseNo, required this.walls, this.current});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // 依空間分組，保持伺服器給的順序
    final rooms = <String, List<CaseWall>>{};
    for (final w in walls) {
      rooms.putIfAbsent(w.roomId, () => []).add(w);
    }
    final maxH = MediaQuery.of(context).size.height * 0.75;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('案件 $caseNo',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('要看哪個空間、哪面牆？',
                    style: TextStyle(fontSize: 13.5, color: cs.outline)),
              ]),
            ),
            IconButton(
              tooltip: '關閉',
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ]),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              for (final e in rooms.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
                  child: Text(
                    e.value.first.roomName.isEmpty
                        ? '空間 ${e.key}'
                        : '${e.value.first.roomName}（${e.key}）',
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600, color: cs.primary),
                  ),
                ),
                for (final w in e.value)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _WallButton(wall: w, isCurrent: w == current),
                  ),
              ],
            ],
          ),
        ),
      ]),
    );
  }
}

class _WallButton extends StatelessWidget {
  final CaseWall wall;
  final bool isCurrent;

  const _WallButton({required this.wall, required this.isCurrent});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: isCurrent ? cs.primaryContainer : cs.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).pop(wall),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            Icon(Icons.view_in_ar_outlined,
                color: isCurrent ? cs.onPrimaryContainer : cs.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                wall.closetName.isEmpty ? '牆面 ${wall.closetId}' : wall.closetName,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isCurrent ? cs.onPrimaryContainer : null,
                ),
              ),
            ),
            if (isCurrent)
              Text('剛建立',
                  style: TextStyle(fontSize: 12.5, color: cs.onPrimaryContainer)),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right,
                color: isCurrent ? cs.onPrimaryContainer : cs.outline),
          ]),
        ),
      ),
    );
  }
}
