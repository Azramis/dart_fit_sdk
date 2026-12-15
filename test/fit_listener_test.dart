import 'dart:io' as io;

import 'package:fit_sdk/fit_sdk.dart';
import 'package:test/test.dart';

void main() {
  group('FitListener', () {
    test('keeps the messages the profile updater added', () {
      final listener = FitListener();
      for (final num in [
        MesgNum.battery,
        MesgNum.tsbSonarMessageEvent,
        MesgNum.tsbSettings,
        MesgNum.tsbDiverConfig,
        MesgNum.napEvent,
      ]) {
        listener.onMesg(Object(), MesgEventArgs(Profile.getMesg(num)));
      }

      final kept = listener.fitMessages;
      expect(kept.batteryMesgs, hasLength(1));
      expect(kept.tsbSonarMessageEventMesgs, hasLength(1));
      expect(kept.tsbSettingsMesgs, hasLength(1));
      expect(kept.tsbDiverConfigMesgs, hasLength(1));
      expect(kept.napEventMesgs, hasLength(1));
    });

    // Both files are hand-written: only the profile updater keeps them in
    // step with the profile, and a missing case drops messages silently.
    test('has a case and a typed list for every message type', () {
      final cases = io.File('lib/fit/fit_listener.dart').readAsStringSync();
      final lists = io.File('lib/fit/fit_messages.dart').readAsStringSync();
      for (final t in MesgType.values) {
        expect(cases, contains('case MesgNum.${t.name}:'),
            reason: t.pascalName);
        expect(lists, contains('List<${t.pascalName}Mesg>'),
            reason: t.pascalName);
      }
    });
  });
}
