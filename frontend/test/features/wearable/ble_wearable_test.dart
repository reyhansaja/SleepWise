import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/wearable/presentation/providers/ble_wearable_provider.dart';

void main() {
  test('parseHeartRateMeasurement membaca format 8-bit dan 16-bit', () {
    expect(parseHeartRateMeasurement([0x00, 72]), 72);
    expect(parseHeartRateMeasurement([0x01, 110, 0]), 110);
    expect(parseHeartRateMeasurement([0x00, 10]), isNull);
    expect(parseHeartRateMeasurement([0x00]), isNull);
  });

  test('parseHuamiSteps membaca total langkah little-endian', () {
    // 8500 = 0x00002134 -> [0x34, 0x21, 0x00, 0x00]
    expect(parseHuamiSteps([0x00, 0x34, 0x21, 0x00, 0x00]), 8500);
    expect(parseHuamiSteps([0x00, 0x01]), isNull);
  });
}
