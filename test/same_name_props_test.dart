import 'package:curtain_mcp_flutter/features/cabinet/cabinet_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('同名規格（A07 上區／下區都叫 aftquantity）：用網頁給的 key 分開記，不會互相蓋掉', () {
    final cabs = parseConfigCabinets([
      {
        'uuid': 'u1',
        'productNo': 'A07',
        'title': '單門收納櫃/2抽屜',
        'props': [
          {'propsName': 'aftquantity', 'key': 'aftquantity:上區層板數量', 'label': '上區層板數量', 'type': 'NUMBER', 'value': 3},
          {'propsName': 'aftquantity', 'key': 'aftquantity:下區層板數量', 'label': '下區層板數量', 'type': 'NUMBER', 'value': 1},
          {'propsName': 'width', 'key': 'width', 'label': 'width', 'type': 'SELECT', 'value': 450},
        ],
      },
    ]);
    final a = actualSpecs(cabs.single);
    expect(a['aftquantity:上區層板數量'], 3);
    expect(a['aftquantity:下區層板數量'], 1);
    expect(a.containsKey('aftquantity'), isFalse);
    final text = actualText(cabs.single, a);
    expect(text, contains('上區層板數量 3'));
    expect(text, contains('下區層板數量 1'));
    expect(text, isNot(contains('數量 3mm'))); // 個數不加 mm
  });

  test('舊版網頁沒給 key：照舊用 propsName', () {
    final cabs = parseConfigCabinets([
      {
        'uuid': 'u1',
        'productNo': 'A01',
        'props': [
          {'propsName': 'height', 'label': '高度', 'type': 'NUMBER', 'value': 2304},
        ],
      },
    ]);
    expect(actualSpecs(cabs.single), {'height': 2304});
    expect(actualText(cabs.single, actualSpecs(cabs.single)), '高度 2304mm');
  });
}
