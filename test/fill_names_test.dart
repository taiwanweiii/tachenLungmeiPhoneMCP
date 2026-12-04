import 'package:curtain_mcp_flutter/features/cabinet/cabinet_sync.dart';
import 'package:curtain_mcp_flutter/features/cabinet/cabinet_web_controller.dart';
import 'package:flutter_test/flutter_test.dart';

ConfigCabinet cab(String no, String title, {Map<String, dynamic> props = const {}, Map<String, String> types = const {},
        Map<String, Map<String, String>> opts = const {}, Map<String, String> labels = const {}}) =>
    ConfigCabinet(
        uuid: 'u-$no', productNo: no, title: title, dims: const {}, props: props,
        labels: labels, types: types, optionLabels: opts);

void main() {
  test('只有品號的已選櫃子：用網站的品名補上；有品名的不動', () {
    const a01 = PickedItem('A01', 'A01', 1);
    const a02 = PickedItem('A02', '雙門衣櫃', 1);
    final out = fillNamesFromConfig([a01, a02], [cab('A01', '單門衣櫃/3抽屜'), cab('A02', '別的名字')]);
    expect(out.map((p) => p.name), ['單門衣櫃/3抽屜', '雙門衣櫃']);
    expect(out.first.label, 'A01 單門衣櫃/3抽屜 ×1');
  });

  test('沒有要補的：回傳同一份', () {
    final list = [const PickedItem('A01', '單門衣櫃', 1)];
    expect(identical(fillNamesFromConfig(list, [cab('A01', 'x')]), list), isTrue);
    final noTitle = [const PickedItem('A01', 'A01', 1)];
    expect(identical(fillNamesFromConfig(noTitle, [cab('A01', 'A01')]), noTitle), isTrue);
  });

  test('選項名稱尾巴的「<」拿掉', () {
    final c = cab('A01', '單門衣櫃',
        props: {'direction': 'L'},
        types: {'direction': 'SELECT'},
        labels: {'direction': '開門方向'},
        opts: {'direction': {'L': '左開門 <'}});
    expect(actualText(c, actualSpecs(c)), '開門方向 左開門');
  });
}
