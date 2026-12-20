import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/widgets/device/device_access_flow.dart';

void main() {
  DeviceGate gate({required bool known, required bool? open}) =>
      DeviceAccessFlow.decideGate(deviceKnown: known, registrationOpen: open);

  test('a phone used every day never asks for the code', () {
    expect(gate(known: true, open: false), DeviceGate.none);
    expect(gate(known: true, open: true), DeviceGate.none);
    expect(gate(known: true, open: null), DeviceGate.none);
  });

  test('a new phone asks for the code once registration is closed', () {
    expect(gate(known: false, open: false), DeviceGate.askCode);
  });

  test('a new phone needs no code while registration is open', () {
    expect(gate(known: false, open: true), DeviceGate.none);
  });

  test('a new phone that cannot read the switch tries again later', () {
    expect(gate(known: false, open: null), DeviceGate.tryLater);
  });
}
