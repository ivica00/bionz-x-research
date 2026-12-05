import 'dart:async';
import 'dart:io';

import 'package:bionz_look_lab/l10n/l10n.dart';
import 'package:bionz_look_lab/models/mods_models.dart';
import 'package:bionz_look_lab/models/phone_mods.dart';
import 'package:bionz_look_lab/screens/mods_tab.dart';
import 'package:bionz_look_lab/screens/phone_mods_controller.dart';
import 'package:bionz_look_lab/services/mods_bridge.dart';
import 'package:bionz_look_lab/services/phone_mods_bridge.dart';
import 'package:bionz_look_lab/services/usb_mods_bridge.dart';
import 'package:bionz_look_lab/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _mtfSha =
    '6abfd294cbd72f36cfda4e6ad4e02ece3754886b145128f823e6593c0b796ad5';

PhoneModsManifest _manifest() => PhoneModsManifest.fromJson(
  File(PhoneModsManifest.assetPath).readAsStringSync(),
);

/// A camera read over USB that can take an install: the Mac's
/// detect_camera() dict (MacDetect.kt).
CameraScan _read({
  List<String> staged = const [],
  bool ready = true,
  String modelCode = '0032858730',
  String? build = '8.2.5.7',
}) => CameraScan(
  stage: 'done',
  usbVendorId: 0x054C,
  usbProductId: 0x0CA8,
  detect: {
    'connected': true,
    'state': 'debugger_ready',
    'debugger_active': true,
    'model_name': 'ILCE-6400',
    'model_code': modelCode,
    'firmware_version': '2.00',
    'mlv2_hook_state': 'unknown',
    'staged_mods': [
      for (final s in staged)
        {'filename': s, 'remote_path': '/tmp_bt/mods/$s', 'sha256': _mtfSha},
    ],
    'im_pid': 152,
  },
  installReady: ready,
  // The phone's own read of the build (CameraBuild.kt); null: a fingerprint
  // the table does not know.
  camera: CameraFacts(
    identityRead: modelCode.isNotEmpty,
    model: 'ILCE-6400',
    modelCode: modelCode,
    firmware: '2.00',
    target: 'ilce_6400',
    hasCatalog: true,
    build: build,
    buildStatus: build == null ? BuildStatus.unknown : BuildStatus.known,
    fingerprint: build == '8.2.6.0' ? 'e1c5b626' : '61e41f02',
  ),
);

class _Camera extends ModsBridge {
  _Camera(this.scan);

  CameraScan scan;
  int scans = 0;

  /// A cable coming or going, as the USB layer reports it.
  final cable = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => cable.stream;

  @override
  Future<ModsCameraStatus> scanCamera() async {
    scans++;
    return statusFromUsbScan(scan);
  }
}

/// The native side, in memory.
class _Phone extends PhoneModsBridge {
  PhoneModsState st = const PhoneModsState();
  CustomImport Function()? nextImport;
  ModPlanPreview plan = const ModPlanPreview();
  ModInstallResult result = const ModInstallResult(
    success: true,
    message: 'Installed',
    wrote: true,
  );

  List<String>? planned;
  List<String>? installed;
  bool? acknowledged;
  int installs = 0;

  @override
  Future<PhoneModsState> state() async => st;

  @override
  Future<CustomImport> importCustomMod() async {
    final r = nextImport!();
    st = r.state;
    return r;
  }

  @override
  Future<PhoneModsState> removeCustomMod(String id) async {
    st = PhoneModsState(custom: [...st.custom.where((c) => c.id != id)]);
    return st;
  }

  @override
  Future<ModPlanPreview> planMods(List<String> mods) async {
    planned = mods;
    return plan;
  }

  @override
  Future<ModInstallResult> installMods({
    required List<String> mods,
    required bool acknowledged,
    void Function(ModInstallProgress)? onProgress,
  }) async {
    installs++;
    installed = mods;
    this.acknowledged = acknowledged;
    onProgress?.call(
      const ModInstallProgress(
        step: 'mlv2_sync',
        message: 'Pushing MenuTouchFull.mod with read-back verification...',
      ),
    );
    onProgress?.call(
      const ModInstallProgress(
        step: 'upload',
        path: '/tmp_bt/mods/.MenuTouchFull.mod.part',
        done: 1,
        total: 4,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return result;
  }
}

const _wifi = CustomModEntry(
  id: 'custom:WiFiSyncTest.mod',
  title: 'WiFiSync',
  filename: 'WiFiSyncTest.mod',
  summary: 'Custom SMOD v2 binary (1 hook(s), 412 B).',
  targetNote: 'Custom .mod · Verify target firmware before enabling',
);

Future<(ModsController, _Phone, _Camera)> _open(
  WidgetTester tester, {
  CameraScan? scan,
  String model = 'ILCE-6400',
  String language = 'en',
  bool tickTouch = true,
}) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final phone = _Phone();
  final camera = _Camera(scan ?? _read());
  final controller = ModsController(
    model == 'ILCE-6400'
        ? camera
        : FakeModsBridge(
            ModsCameraStatus(state: ModsCameraState.found, model: model),
          ),
    phoneMods: PhoneModsController(
      phone,
      loadManifest: () async => _manifest(),
    ),
  );
  addTearDown(controller.dispose);
  addTearDown(camera.cable.close);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildLabTheme(),
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: ModsTab(controller: controller)),
    ),
  );
  await tester.pumpAndSettle();
  if (model == 'ILCE-6400') {
    await controller.scan();
    await tester.pumpAndSettle();
  }
  // The Mac ticks nothing by default (catalog.py: MenuTouchFull
  // default_enabled is False since #1188): the owner ticks the touch mod,
  // when this camera can take it.
  final touch = find.byKey(const ValueKey('phoneMod-menu_touch_full'));
  if (tickTouch &&
      touch.evaluate().isNotEmpty &&
      tester.widget<Checkbox>(touch).onChanged != null &&
      _ticked(tester, 'menu_touch_full') == false) {
    await _tapKey(tester, 'phoneMod-menu_touch_full');
  }
  return (controller, phone, camera);
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final f = find.byKey(ValueKey(key));
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

bool? _ticked(WidgetTester tester, String id) =>
    tester.widget<Checkbox>(find.byKey(ValueKey('phoneMod-$id'))).value;

Finder _inRow(String id, Finder matching) =>
    find.descendant(of: find.byKey(ValueKey('mod-$id')), matching: matching);

Finder _inSheet(String id, Finder matching) => find.descendant(
  of: find.byKey(ValueKey('modSheet-$id')),
  matching: matching,
);

/// Opens a mod's sheet by tapping its row, and its Mod Manager fold.
/// A mod's sheet: the arrow of a ready mod, the row of one not ready.
Future<void> _openSheet(WidgetTester tester, String id) async {
  final info = find.byKey(ValueKey('modInfo-$id'));
  await _tapKey(tester, info.evaluate().isEmpty ? 'mod-$id' : 'modInfo-$id');
  await _tapKey(tester, 'modMacFold');
}

/// The "How it works" sheet's technical details.
Future<void> _openDetails(WidgetTester tester) async {
  await _tapKey(tester, 'modsHelp');
  await _tapKey(tester, 'modsTechDetails');
}

/// Closes a sheet or a dialog.
Future<void> _dismiss(WidgetTester tester) async {
  await tester.tapAt(const Offset(10, 10));
  await tester.pumpAndSettle();
}

bool _enabled(WidgetTester tester, String key) =>
    tester.widget<FilledButton>(find.byKey(ValueKey(key))).onPressed != null;

String _barNote(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('modsBarNote'))).data!;

/// Through "Before you install" and the confirm: [ack] the warnings too.
Future<void> _installThrough(WidgetTester tester, {bool ack = false}) async {
  await _tapKey(tester, 'installMods');
  await _tapKey(tester, 'phoneModsBattery');
  if (ack) await _tapKey(tester, 'phoneModsAcknowledge');
  await _tapKey(tester, 'phoneModsContinue');
  await tester.tap(find.byKey(const ValueKey('phoneModsConfirm')));
  await tester.pumpAndSettle();
}

const _touchOnly = {
  'has_changes': true,
  'mods_to_add': [
    {'id': 'menu_touch_full', 'filename': 'MenuTouchFull.mod'},
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('phone_mods.json', () {
    test('serves every target of the Mod Manager, each build its files', () {
      final m = _manifest();
      expect(
        [for (final t in m.targets) t.targetId],
        ['ilce_6400', 'ilce_6400a'],
      );
      final t = m.forModel('ILCE-6400')!;
      expect((t.model, t.firmware), ('ILCE-6400', '2.00'));
      expect(t.builds, ['8.2.5.7', '8.2.6.0']);
      expect(t.buildProbe, isTrue);
      expect(t.loaderRelease, 'mlv2-layout-build-5');
      List<String> files(String build) => [
        for (final e in t.mods)
          if (t.pin(e.id, build)!.available) e.filename,
      ];
      expect(files('8.2.5.7'), [
        'MenuTouchFull.mod',
        'Arrivederci.mod',
        'RearLcd60fps.mod',
        'OpenGateSensor.mod',
        'OpenGate32.mod',
        'WiFiSync.mod',
      ]);
      expect(files('8.2.6.0'), [
        'MenuTouchFull.mod',
        'RearLcd60fps.mod',
        'ModsTabLook.mod',
        'OpenGateSensor.mod',
        'OpenGate32.mod',
        'WiFiSync.mod',
      ]);
      // FilmSimulations and FilmPost: in the Mac's catalog, no file on either
      // build: the phone's Mod Loader v2 cannot read their per-build hooks.
      for (final id in ['film_simulations', 'film_post']) {
        for (final b in t.builds) {
          expect(t.pin(id, b)!.available, isFalse, reason: '$id $b');
          expect(t.pin(id, b)!.reason, contains('"TGT1"'), reason: '$id $b');
        }
      }
      // WiFiSync: one package for both builds, the file the repository commits.
      expect(t.entry('wifisync')!.builds, ['8.2.5.7', '8.2.6.0']);
      expect(
        t.pin('wifisync', '8.2.5.7')!.sha256,
        t.pin('wifisync', '8.2.6.0')!.sha256,
      );
      expect(
        t.pin('wifisync', '8.2.5.7')!.source!.label,
        'mods/wifisync/WiFiSync.mod @ 05179687',
      );
      // An unknown build: no file made for one build (controller ruling).
      expect(files('9.9.9.9'), isEmpty);
      expect(t.pin('menu_touch_full', null)!.available, isFalse);
      // Before a read, the screen shows the builds that have a file.
      expect(t.pin('rear_lcd_60fps', null, anyBuild: true)!.available, isTrue);
      expect(t.entry('rear_lcd_60fps')!.builds, ['8.2.5.7', '8.2.6.0']);
      // One file serves both builds (same offsets and code, checked offline).
      expect(
        t.pin('rear_lcd_60fps', '8.2.5.7')!.sha256,
        t.pin('rear_lcd_60fps', '8.2.6.0')!.sha256,
      );
      // Arrivederci: the 8.2.5.7 file is the tone curve only (nothing saved in
      // Backup.bin); the 8.2.6.0 and ILCE-6400A files keep their colour matrix
      // and stay on the computer.
      final arri8257 = t.pin('arrivederci', '8.2.5.7')!;
      expect(arri8257.available, isTrue);
      expect(arri8257.computerOnly, isFalse);
      expect(arri8257.size, 1692);
      // Its own warning replaces the catalog's (colour matrix in Backup.bin).
      expect(arri8257.warning, startsWith('Tone curve only on 8.2.5.7'));
      expect(t.pin('arrivederci', '8.2.6.0')!.warning, isNull);
      expect(t.pin('menu_touch_full', '8.2.5.7')!.warning, isNull);
      expect(
        arri8257.source!.label,
        'mods/ilce_6400_8257/Arrivederci.mod @ fa9f5cc7',
      );
      for (final (target, build) in [
        (t, '8.2.6.0'),
        (m.forModel('ILCE-6400A')!, m.forModel('ILCE-6400A')!.builds.first),
      ]) {
        final arri = target.pin('arrivederci', build)!;
        expect(arri.available, isFalse, reason: build);
        expect(arri.reason, startsWith('Computer only for now'), reason: build);
      }
      final mtf = t.pin('menu_touch_full', '8.2.5.7')!;
      expect(mtf.sha256, _mtfSha);
      expect(mtf.size, 3016);
      expect(mtf.source!.label, 'mlv2-layout-build-5 / MenuTouchFull.mod');
      expect(
        t.pin('open_gate_32', '8.2.5.7')!.source!.label,
        'mods/ilce_6400_8257/OpenGate32.mod @ f958fd4e',
      );
      // The Mac's own SMOD v1 file for 8.2.6.0, with the phone's note.
      final v1 = t.pin('menu_touch_full', '8.2.6.0')!;
      expect(v1.smodVersion, 1);
      expect(
        v1.note,
        contains('Not run from the phone on an 8.2.6.0 camera yet'),
      );
      // ModsTabLook: the 8.2.6.0 file; the 8.2.5.7 port waits for a Mod Loader
      // release that looks for its hook there.
      expect(t.pin('mods_tab_look', '8.2.6.0')!.available, isTrue);
      final tabLook = t.pin('mods_tab_look', '8.2.5.7')!;
      expect(tabLook.available, isFalse);
      expect(
        tabLook.reason,
        contains('looks for its hook at the 8.2.6.0 address only'),
      );
    });

    test('the ILCE-6400A has its catalog and no Mod Loader yet', () {
      final a = _manifest().forModel('ILCE-6400A')!;
      expect(a.firmware, '1.01');
      expect(a.buildProbe, isFalse);
      expect(a.loaderRelease, isNull);
      expect(a.loaderReason, startsWith('Install from the computer for now'));
      expect(a.pin('menu_touch_full', null)!.available, isTrue);
    });

    test('covers every mod of each catalog target', () {
      final cat = ModsCatalog.fromJson(
        File(ModsCatalog.assetPath).readAsStringSync(),
      );
      for (final t in _manifest().targets) {
        expect(
          [for (final p in t.mods) p.id],
          [for (final m in cat.forModel(t.model)!.mods) m.id],
          reason: t.targetId,
        );
      }
    });
  });

  group('models', () {
    test('per-mod status from the Mac receipt\'s lists', () {
      final r = ModInstallResult.fromMap({
        'success': true,
        'message': 'Installed',
        'wrote': true,
        'receipt': {
          'mlv2_sync': {
            'mods_pushed': [
              {'filename': 'OpenGate32.mod', 'sha256': 'x'},
            ],
            'mods_reloaded': [
              {'filename': 'CustomProbe.mod', 'base': '0x7f00001'},
            ],
            'mods_removed': ['OpenGateSensor.mod'],
          },
        },
      });
      final plan = ModPlanPreview.fromMap({
        'has_changes': true,
        'mods_to_add': [
          {'id': 'open_gate_32', 'title': 'OG', 'filename': 'OpenGate32.mod'},
        ],
        'mods_to_update': [
          {
            'id': 'custom:CustomProbe.mod',
            'title': 'Probe',
            'filename': 'CustomProbe.mod',
          },
        ],
        'mods_to_keep': [
          {
            'id': 'menu_touch_full',
            'title': 'MTF',
            'filename': 'MenuTouchFull.mod',
          },
        ],
        'mods_to_remove': [
          {
            'filename': 'OpenGateSensor.mod',
            'remote_path': '/tmp_bt/mods/OpenGateSensor.mod',
          },
        ],
      });
      expect(plan.push, ['OpenGate32.mod', 'CustomProbe.mod']);
      expect(modOutcomes(r, plan), {
        'OpenGate32.mod': ModOutcome.installed,
        'CustomProbe.mod': ModOutcome.installed,
        'MenuTouchFull.mod': ModOutcome.alreadyThere,
        'OpenGateSensor.mod': ModOutcome.removed,
      });
      final failed = ModInstallResult.fromMap({
        'success': false,
        'message': 'mlv2_guard install failed',
        'wrote': true,
        'step': '[mlv2_sync] Applying Mod Loader v2 hooks (install)...',
      });
      expect(failed.wrote, isTrue);
      expect(failed.step, startsWith('[mlv2_sync]'));
      expect(modOutcomes(failed, plan)['OpenGate32.mod'], ModOutcome.notDone);
    });

    test('a plan carries a code for each blocker, generic when missing', () {
      final plan = ModPlanPreview.fromMap({
        'blocking_errors': ['Too many runtime mods enabled (13 > 12).', 'x'],
        'blocking_error_codes': ['too_many'],
        'phone_blockers': ['Detect the camera first.'],
        'phone_blocker_codes': ['not_read'],
      });
      expect(plan.blockerCodes, ['too_many', 'generic', 'not_read']);
      expect(ModPlanPreview.failed('y', code: 'not_read').blockerCodes, [
        'not_read',
      ]);
      expect(
        PhoneModsState.fromMap({
          'lastImport': {'error': 'Ignored x.txt', 'error_code': 'not_mod'},
        }).importErrorCodeLate,
        'not_mod',
      );
    });

    test('a custom entry shows its SMOD version and AUTO_ON', () {
      final e = CustomModEntry.fromMap({
        'id': 'custom:Old.mod',
        'filename': 'Old.mod',
        'smod': {
          'version': 1,
          'auto_on': true,
          'sha256': 'ab',
          'file_size': 2048,
        },
      });
      expect((e.version, e.autoOn, e.fileSize), (1, true, 2048));
    });

    test('an import that ended while the app was recreated', () {
      final st = PhoneModsState.fromMap({
        'custom': [
          {'id': 'custom:A.mod', 'filename': 'A.mod'},
        ],
        'lastImport': {
          'added': {'id': 'custom:A.mod', 'filename': 'A.mod'},
        },
      });
      expect(st.importedLate, 'A.mod');
      expect(
        PhoneModsState.fromMap({
          'lastImport': {'error': 'Ignored x.txt'},
        }).importErrorLate,
        'Ignored x.txt',
      );
    });
  });

  group('the USB channel', () {
    const channel = MethodChannel('com.bionz.looklab/mods');

    test('planMods and installMods carry the ids and the tick', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'planMods') {
          return {
            'has_changes': true,
            'mods_to_add': [
              {'id': 'menu_touch_full', 'filename': 'MenuTouchFull.mod'},
            ],
            'phone_blockers': <Object>[],
          };
        }
        if (call.method != 'installMods') return null;
        await messenger.handlePlatformMessage(
          channel.name,
          const StandardMethodCodec().encodeMethodCall(
            const MethodCall('installProgress', {
              'step': 'upload',
              'path': '/tmp_bt/mlv2/core.bin.tmp',
              'done': 2,
              'total': 15,
            }),
          ),
          (_) {},
        );
        return {
          'success': true,
          'message': 'Installed',
          'wrote': true,
          'receipt': {'mlv2_sync': <String, Object>{}},
          'receipt_path': '/data/install-receipt-20261130-045101.json',
          'logs': ['[receipt] Receipt saved to /data/x.json'],
          'log': ['a'],
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      const bridge = PlatformPhoneModsBridge();
      final plan = await bridge.planMods(['menu_touch_full']);
      expect(plan.push, ['MenuTouchFull.mod']);
      final seen = <ModInstallProgress>[];
      final result = await bridge.installMods(
        mods: ['menu_touch_full'],
        acknowledged: true,
        onProgress: seen.add,
      );
      expect(calls.map((c) => c.method), ['planMods', 'installMods']);
      expect(calls[1].arguments, {
        'mods': ['menu_touch_full'],
        'acknowledged': true,
      });
      expect(result.success, isTrue);
      expect(result.receiptPath, '/data/install-receipt-20261130-045101.json');
      expect(seen.single.isUpload, isTrue);
    });

    test('Export receipts asks the phone and answers how many', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async => 3);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final bridge = UsbModsBridge();
      expect(bridge.keepsReceipts, isTrue);
      expect(await bridge.exportReceipts(), 3);
      expect(FakeModsBridge().keepsReceipts, isFalse);
    });

    test('an upload count keeps its step message', () {
      const step = ModInstallProgress(step: 'mlv2_sync', message: 'Pushing');
      const up = ModInstallProgress(step: 'upload', done: 1, total: 2);
      final merged = step.withUpload(up);
      expect(
        (merged.step, merged.message, merged.done),
        ('mlv2_sync', 'Pushing', 1),
      );
    });
  });

  group('Install from the phone', () {
    testWidgets(
      'lists what this build can install, says why not for the rest',
      (tester) async {
        await _open(tester, tickTouch: false);
        // The phone's files, in the technical details of "How it works".
        await _openDetails(tester);
        expect(
          find.text('ILCE-6400 · firmware 2.00 · internal build 8.2.5.7'),
          findsOneWidget,
        );
        await _dismiss(tester);
        // The Mac's default since #1188: nothing ticked, the touch mod too.
        expect(_ticked(tester, 'menu_touch_full'), isFalse);
        await _tapKey(tester, 'phoneMod-menu_touch_full');
        expect(_ticked(tester, 'menu_touch_full'), isTrue);
        // Arrivederci's 8.2.5.7 file (tone curve only) can be ticked, and its
        // sheet gives this file's warning, not the colour-matrix one.
        expect(
          find.byKey(const ValueKey('phoneMod-arrivederci')),
          findsOneWidget,
        );
        await _openSheet(tester, 'arrivederci');
        expect(
          _inSheet(
            'arrivederci',
            find.textContaining('it changes the tone curve only'),
          ),
          findsOneWidget,
        );
        expect(
          _inSheet(
            'arrivederci',
            find.text(
              'For S-Log3 video. Switch it off before power-off, or its colors stay saved.',
            ),
          ),
          findsNothing,
        );
        await _dismiss(tester);
        // What the phone cannot install is listed apart, each with why.
        expect(
          _inRow(
            'mods_tab_look',
            find.text(
              'Exists for version 8.2.6.0, not yet for your version 8.2.5.7.',
            ),
          ),
          findsOneWidget,
        );
        // The film mods are listed apart too: a file exists on the computer,
        // none the phone can send yet.
        for (final id in ['film_simulations', 'film_post']) {
          expect(find.byKey(ValueKey('phoneMod-$id')), findsNothing);
          expect(
            _inRow(id, find.text('Not on the phone yet for your A6400.')),
            findsOneWidget,
          );
        }
        // Its sheet says why first; the computer's own words folded.
        await _openSheet(tester, 'mods_tab_look');
        expect(
          _inSheet(
            'mods_tab_look',
            find.text(
              'Exists for version 8.2.6.0, not yet for your version 8.2.5.7.',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('modSheetTick')),
          findsNothing,
          reason: 'nothing to tick',
        );
        await _dismiss(tester);
        // An installable mod: how it was tried on this build.
        await _openSheet(tester, 'open_gate_sensor');
        expect(
          _inSheet(
            'open_gate_sensor',
            find.text('Experimental · Only tried in simulation'),
          ),
          findsOneWidget,
        );
        await _dismiss(tester);
        expect(_enabled(tester, 'installMods'), isTrue);
        expect(find.text('Install 1 mod on the A6400'), findsOneWidget);
      },
    );

    testWidgets('the 6400A: its catalog, installed from the computer for now', (
      tester,
    ) async {
      await _open(tester, model: 'ILCE-6400A');
      // Nothing can be ticked: no Mod Loader v2 is published for this body.
      expect(
        find.byKey(const ValueKey('phoneMod-menu_touch_full')),
        findsNothing,
      );
      await _openSheet(tester, 'menu_touch_full');
      expect(
        _inSheet(
          'menu_touch_full',
          find.text(
            'The phone can\'t install mods on your A6400A yet: use a computer.',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.text('For A6400A, firmware 1.01. Up to 12 mods on at once.'),
        findsOneWidget,
      );
      await _dismiss(tester);
      expect(find.byKey(const ValueKey('installMods')), findsNothing);
    });

    testWidgets('build 8.2.6.0 read: its own files, RearLcd60fps too', (
      tester,
    ) async {
      await _open(tester, scan: _read(build: '8.2.6.0'));
      await _openDetails(tester);
      expect(find.text('8.2.6.0'), findsOneWidget);
      expect(
        find.text('ILCE-6400 · firmware 2.00 · internal build 8.2.6.0'),
        findsOneWidget,
      );
      await _dismiss(tester);
      final rear = find.byKey(const ValueKey('phoneMod-rear_lcd_60fps'));
      await tester.ensureVisible(rear);
      expect(tester.widget<Checkbox>(rear).onChanged, isNotNull);
      // Its only proof is "Unicorn Verified": tried in simulation only.
      expect(
        _inRow('rear_lcd_60fps', find.text('Only tried in simulation')),
        findsOneWidget,
      );
      await _tapKey(tester, 'phoneMod-rear_lcd_60fps');
      expect(find.text('Install 2 mods on the A6400'), findsOneWidget);
      // The Mac's touch mod: run on a real camera from the computer.
      expect(
        _inRow('menu_touch_full', find.text('Tried on a real A6400')),
        findsOneWidget,
      );
    });

    testWidgets('WiFiSync on build 8.2.5.7: tried on a real camera', (
      tester,
    ) async {
      await _open(tester, scan: _read(build: '8.2.5.7'));
      final row = find.byKey(const ValueKey('phoneMod-wifisync'));
      await tester.ensureVisible(row);
      expect(tester.widget<Checkbox>(row).onChanged, isNotNull);
      expect(
        _inRow('wifisync', find.text('Photos to your phone over Wi-Fi')),
        findsOneWidget,
      );
      expect(
        _inRow('wifisync', find.text('Tried on a real A6400')),
        findsOneWidget,
      );
      await _openSheet(tester, 'wifisync');
      expect(
        _inSheet(
          'wifisync',
          find.text(
            'Sends your photos to the phone over the camera\'s Wi-Fi.',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('WiFiSync on build 8.2.6.0: tried in simulation only', (
      tester,
    ) async {
      await _open(tester, scan: _read(build: '8.2.6.0'));
      final row = find.byKey(const ValueKey('phoneMod-wifisync'));
      await tester.ensureVisible(row);
      expect(tester.widget<Checkbox>(row).onChanged, isNotNull);
      expect(
        _inRow('wifisync', find.text('Only tried in simulation')),
        findsOneWidget,
      );
    });

    testWidgets('an unknown build: no file made for one build', (tester) async {
      await _open(tester, scan: _read(build: null));
      expect(
        find.byKey(const ValueKey('phoneMod-menu_touch_full')),
        findsNothing,
      );
      await _openSheet(tester, 'menu_touch_full');
      expect(
        _inSheet(
          'menu_touch_full',
          find.text(
            'Made for version 8.2.5.7, 8.2.6.0: your camera\'s version wasn\'t recognized.',
          ),
        ),
        findsOneWidget,
      );
      await _dismiss(tester);
      expect(find.byKey(const ValueKey('installMods')), findsNothing);
      await _openDetails(tester);
      expect(find.text('Unknown (61e41f02)'), findsOneWidget);
    });

    testWidgets('mods already in the camera start ticked', (tester) async {
      await _open(tester, scan: _read(staged: ['OpenGate32.mod']));
      expect(_ticked(tester, 'open_gate_32'), isTrue);
    });

    testWidgets(
      'before you install, removals in red, warnings ticked, confirm, progress',
      (tester) async {
        final (controller, phone, camera) = await _open(
          tester,
          scan: _read(staged: ['OpenGateSensor.mod']),
        );
        phone.plan = ModPlanPreview.fromMap({
          'has_changes': true,
          'requires_confirmation': true,
          'warnings': [
            'Open Gate 3:2 (5.1K / 6K / Full-FOV -> 3240x2160 + Submenu): '
                'Emulator-verified (Unicorn + live sony-a6400 QEMU).',
          ],
          'mods_to_add': [
            {'id': 'open_gate_32', 'title': 'OG', 'filename': 'OpenGate32.mod'},
          ],
          'mods_to_keep': [
            {
              'id': 'menu_touch_full',
              'title': 'MTF',
              'filename': 'MenuTouchFull.mod',
            },
          ],
          'mods_to_remove': [
            {
              'filename': 'OpenGateSensor.mod',
              'remote_path': '/tmp_bt/mods/OpenGateSensor.mod',
            },
          ],
          'phone_blockers': <Object>[],
        });
        phone.result = const ModInstallResult(
          success: true,
          message: 'Installed',
          wrote: true,
          receiptPath: '/data/mod-manager/receipts/install-receipt-1.json',
          receipt: {
            'mlv2_sync': {
              'mods_pushed': [
                {'filename': 'OpenGate32.mod'},
              ],
              'mods_removed': ['OpenGateSensor.mod'],
            },
          },
        );
        // The staged mod starts ticked; the owner unticks it and ticks another.
        await _tapKey(tester, 'phoneMod-open_gate_sensor');
        await _tapKey(tester, 'phoneMod-open_gate_32');
        expect(find.text('Install 2 mods on the A6400'), findsOneWidget);
        final scansBefore = camera.scans;

        await _tapKey(tester, 'installMods');
        expect(phone.planned, ['menu_touch_full', 'open_gate_32']);
        expect(find.text('Before you install'), findsOneWidget);
        // What is removed, in its own red block, by its plain title.
        final removed = find.byKey(const ValueKey('phoneModsRemoveList'));
        expect(removed, findsOneWidget);
        Finder inRemoved(Finder f) => find.descendant(of: removed, matching: f);
        expect(inRemoved(find.text('Removed from the camera')), findsOneWidget);
        expect(
          inRemoved(find.text('· Open Gate video, step 1')),
          findsOneWidget,
        );
        expect(
          inRemoved(find.text('Your photos and the card are not touched.')),
          findsOneWidget,
        );
        expect(find.text('· Open Gate video, 3:2'), findsOneWidget);
        expect(find.text('· Touch menus'), findsOneWidget);
        // The three things to know; the checks and /tmp_bt folded.
        expect(
          find.textContaining('The loader and the ticked mods'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Working memory only'),
          findsOneWidget,
        );
        expect(
          find.textContaining('To undo: turn the camera off'),
          findsOneWidget,
        );
        expect(find.textContaining('SHA-256'), findsNothing);
        expect(find.textContaining('/tmp_bt'), findsNothing);
        await _tapKey(tester, 'phoneModsCheckedFold');
        expect(find.textContaining('SHA-256'), findsOneWidget);
        await _tapKey(tester, 'phoneModsTechFold');
        expect(find.textContaining('/tmp_bt'), findsOneWidget);
        // The warning in plain words; the computer's English folded.
        expect(find.text('Read before you continue'), findsOneWidget);
        expect(
          find.text(
            'Open Gate video, 3:2: Only tried in simulation. Try step 1 '
            'first. One Open Gate mod at a time.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Emulator-verified'), findsNothing);
        // The battery and the warnings each need their own tick.
        expect(_enabled(tester, 'phoneModsContinue'), isFalse);
        await _tapKey(tester, 'phoneModsBattery');
        expect(_enabled(tester, 'phoneModsContinue'), isFalse);
        await _tapKey(tester, 'phoneModsAcknowledge');
        await _tapKey(tester, 'phoneModsContinue');
        // The confirm repeats the removals and names the warnings read.
        expect(find.text('Write to the camera now?'), findsOneWidget);
        expect(
          find.text(
            "The mod loader and 1 mod go into the camera's working memory, 1 "
            'is removed. Turning the camera off erases them.',
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('phoneModsRemoveList')),
          findsOneWidget,
        );
        expect(
          find.text('Warnings you read: Open Gate video, 3:2'),
          findsOneWidget,
        );
        expect(find.text('Install on the camera'), findsOneWidget);
        expect(phone.installs, 0, reason: 'nothing written before the confirm');

        await tester.tap(find.byKey(const ValueKey('phoneModsConfirm')));
        await tester.pump();
        expect(find.text('Installing mods'), findsOneWidget);
        expect(find.text('Copying to the camera'), findsOneWidget);
        expect(find.text('Touch menus: 25 %'), findsOneWidget);
        expect(
          find.text('Don\'t unplug the camera.'),
          findsOneWidget,
        );
        // The Mac's own step message, folded.
        expect(
          find.text('Pushing MenuTouchFull.mod with read-back verification...'),
          findsNothing,
        );
        await tester.pumpAndSettle();
        expect(phone.installed, ['menu_touch_full', 'open_gate_32']);
        expect(phone.acknowledged, isTrue);
        expect(find.text('Mods installed'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('outcome-OpenGateSensor.mod')),
            matching: find.text('Removed'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('outcome-MenuTouchFull.mod')),
            matching: find.text('Already on the camera'),
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('Install report kept on the phone'),
          findsOneWidget,
        );
        await _tapKey(tester, 'phoneModsClose');
        expect(
          camera.scans,
          greaterThan(scansBefore),
          reason: 'checked again after',
        );
        expect(controller.phoneMods.installing, isFalse);
      },
    );

    testWidgets('without warnings there is no tick to give', (tester) async {
      final (_, phone, _) = await _open(tester);
      phone.plan = ModPlanPreview.fromMap(_touchOnly);
      await _tapKey(tester, 'installMods');
      expect(find.byKey(const ValueKey('phoneModsAcknowledge')), findsNothing);
      expect(find.byKey(const ValueKey('phoneModsRemoveList')), findsNothing);
      await _tapKey(tester, 'phoneModsBattery');
      await _tapKey(tester, 'phoneModsContinue');
      await tester.tap(find.byKey(const ValueKey('phoneModsConfirm')));
      await tester.pumpAndSettle();
      expect(phone.acknowledged, isFalse);
    });

    testWidgets('the last install log is in the card, folded', (tester) async {
      final (_, phone, _) = await _open(tester);
      phone.plan = ModPlanPreview.fromMap(_touchOnly);
      phone.result = const ModInstallResult(
        success: true,
        message: 'Installed',
        wrote: true,
        log: ['+    1 ms  debugger EXEC id=4 `mkdir -p /tmp_bt/mlv2`'],
      );
      await _installThrough(tester);
      await _tapKey(tester, 'phoneModsClose');
      await _openDetails(tester);
      await _tapKey(tester, 'modsRawLog');
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is SelectableText &&
              (w.data ?? '').contains('Last install:') &&
              (w.data ?? '').contains('mkdir -p /tmp_bt/mlv2'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('B: a camera that left before the confirm, nothing written', (
      tester,
    ) async {
      final (_, phone, camera) = await _open(tester);
      phone.plan = ModPlanPreview.fromMap(_touchOnly);
      await _tapKey(tester, 'installMods');
      await _tapKey(tester, 'phoneModsBattery');
      await _tapKey(tester, 'phoneModsContinue');
      expect(find.text('Write to the camera now?'), findsOneWidget);
      // The camera turns itself off while the confirm dialog is open.
      camera.scan = const CameraScan(stage: 'no_camera');
      camera.cable.add(null);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('phoneModsConfirm')));
      await tester.pumpAndSettle();
      expect(phone.installs, 0, reason: 'nothing is sent to a camera not read');
      expect(find.text('Installing mods'), findsNothing);
      expect(find.text('Install stopped'), findsOneWidget);
      expect(
        find.text(
          'The camera is no longer ready (unplugged or changed). Check it '
          'again. Nothing was written.',
        ),
        findsOneWidget,
      );
      expect(find.text('Nothing was written to the camera.'), findsOneWidget);
      await _tapKey(tester, 'phoneModsClose');
      expect(find.text('Install stopped'), findsNothing);
    });

    testWidgets('C: stopped after a write, in French: restart to erase', (
      tester,
    ) async {
      final (_, phone, _) = await _open(tester, language: 'fr');
      phone.plan = ModPlanPreview.fromMap(_touchOnly);
      phone.result = const ModInstallResult(
        success: false,
        message: 'mlv2_guard install failed: GUARD_EXIT=1',
        code: 'unknown_state',
        wrote: true,
        step: '[mlv2_sync] Applying Mod Loader v2 hooks (install)...',
      );
      await _installThrough(tester);
      expect(find.text('Installation arrêtée'), findsOneWidget);
      expect(
        find.text(
          'État de l\'appareil inconnu : éteignez-le puis rallumez-le, et réessayez.',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('pour effacer ce qui a été copié'),
        findsOneWidget,
      );
      expect(find.textContaining("Rien n'a été écrit"), findsNothing);
      // The raw text and where it stopped, folded.
      expect(
        find.text('mlv2_guard install failed: GUARD_EXIT=1'),
        findsNothing,
      );
      await _tapKey(tester, 'installFailureDetails');
      expect(
        find.text('mlv2_guard install failed: GUARD_EXIT=1'),
        findsOneWidget,
      );
      expect(
        find.text(
          "Arrêté à : Copie vers l'appareil ([mlv2_sync] Applying Mod "
          'Loader v2 hooks (install)...)',
        ),
        findsOneWidget,
      );
    });

    testWidgets('B and C follow what was written, never the other way', (
      tester,
    ) async {
      final (_, phone, _) = await _open(tester);
      phone.plan = ModPlanPreview.fromMap(_touchOnly);
      phone.result = const ModInstallResult(
        success: false,
        message: 'USB exchange failed: timeout. Nothing was written.',
        code: 'usb_lost',
      );
      await _installThrough(tester);
      expect(
        find.text(
          'USB connection lost: plug back in, then try again. Nothing was written.',
        ),
        findsOneWidget,
      );
      expect(find.text('Nothing was written to the camera.'), findsOneWidget);
      expect(
        find.textContaining('Nothing permanent was changed'),
        findsNothing,
      );
    });

    testWidgets('an identity not read positively: the bar says so (A)', (
      tester,
    ) async {
      await _open(tester, scan: _read(modelCode: '', ready: false));
      expect(_enabled(tester, 'installMods'), isFalse);
      expect(
        _barNote(tester),
        'Could not confirm the A6400 at firmware 2.00: nothing will be written. Replug and check again.',
      );
    });

    testWidgets('A: an identity refused at the plan, values read folded', (
      tester,
    ) async {
      final (_, phone, _) = await _open(tester);
      phone.plan = const ModPlanPreview(
        hasChanges: true,
        phoneBlockers: [
          'Could not confirm the camera model and firmware (read: model '
              'ILCE-6400, product code none, firmware 2.00; the catalog is for '
              'ILCE-6400 firmware 2.00). Nothing was written.',
        ],
        phoneBlockerCodes: ['identity'],
      );
      await _tapKey(tester, 'installMods');
      expect(find.text("Can't install right now"), findsOneWidget);
      expect(
        find.textContaining('Could not confirm the A6400'),
        findsOneWidget,
      );
      expect(find.text('Nothing was written to the camera.'), findsOneWidget);
      await _tapKey(tester, 'refusalDetails');
      expect(
        find.text(
          'Read: model ILCE-6400, product code 0032858730, firmware '
          '2.00.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('the catalog is for'), findsOneWidget);
      expect(phone.installs, 0);
    });

    testWidgets('mods staged from the computer are listed as kept (E)', (
      tester,
    ) async {
      final (_, phone, _) = await _open(tester);
      phone.plan = ModPlanPreview.fromMap({
        ..._touchOnly,
        'phone_kept': ['Arrivederci.mod'],
      });
      await _tapKey(tester, 'installMods');
      expect(
        find.text(
          "Installed from the computer, kept (the phone can't install them)",
        ),
        findsOneWidget,
      );
      expect(find.text('· ARRI look for S-Log3 video'), findsOneWidget);
      expect(find.byKey(const ValueKey('phoneModsRemoveList')), findsNothing);
    });

    testWidgets('a reload the MENU did not pick up says how to load it (I)', (
      tester,
    ) async {
      final (_, phone, _) = await _open(tester);
      phone.plan = ModPlanPreview.fromMap({
        'has_changes': true,
        'mods_to_update': [
          {'id': 'menu_touch_full', 'filename': 'MenuTouchFull.mod'},
        ],
      });
      phone.result = const ModInstallResult(
        success: true,
        message: 'Installed',
        wrote: true,
        reloadPending: ['MenuTouchFull.mod'],
      );
      await _installThrough(tester);
      expect(
        find.text(
          'Touch menus: updated. Open MENU on the camera to load the new '
          'version.',
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('outcome-MenuTouchFull.mod')),
          matching: find.text('Updated: open MENU on the camera'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('A: a blocked plan says why in plain words, writes nothing', (
      tester,
    ) async {
      final (_, phone, _) = await _open(tester);
      phone.plan = const ModPlanPreview(
        hasChanges: true,
        blockingErrors: [
          'Mutually exclusive mods cannot both be ON: Open Gate 3:2 (Sensor '
              'Stage) and Open Gate 3:2',
        ],
        blockingErrorCodes: ['exclusive'],
      );
      await _tapKey(tester, 'phoneMod-open_gate_sensor');
      await _tapKey(tester, 'phoneMod-open_gate_32');
      await _tapKey(tester, 'installMods');
      expect(find.byKey(const ValueKey('phoneModsBlocked')), findsOneWidget);
      expect(
        find.text(
          "Open Gate video, step 1 and Open Gate video, 3:2 can't both be on: "
          'untick one.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Mutually exclusive'), findsNothing);
      await _tapKey(tester, 'refusalDetails');
      expect(find.textContaining('Mutually exclusive'), findsOneWidget);
      expect(phone.installed, isNull);
    });

    testWidgets('A: nothing to change', (tester) async {
      final (_, phone, _) = await _open(tester);
      phone.plan = const ModPlanPreview();
      await _tapKey(tester, 'installMods');
      expect(find.text("Can't install right now"), findsOneWidget);
      expect(
        find.text(
          'Nothing to change: the camera already has these mods and the mod '
          'loader is running.',
        ),
        findsOneWidget,
      );
      expect(phone.installs, 0);
    });

    testWidgets(
      'a custom .mod: refused in plain words, then added, then removed',
      (tester) async {
        final (_, phone, _) = await _open(tester);
        phone.nextImport = () => const CustomImport(
          PhoneModsState(),
          error: "Mod filename 'Foo.MOD' must be ASCII alphanumeric/._- and end with .mod",
          errorCode: 'name',
        );
        await _tapKey(tester, 'addCustomMod');
        expect(
          find.text(
            'Not added: A .mod name with letters, numbers, dots, dashes and '
            'underscores only.',
          ),
          findsOneWidget,
        );
        await _tapKey(tester, 'customRefusedDetails');
        expect(
          find.text(
            "Mod filename 'Foo.MOD' must be ASCII alphanumeric/._- and end with .mod",
          ),
          findsOneWidget,
        );
        phone.nextImport = () =>
            const CustomImport(PhoneModsState(custom: [_wifi]), added: _wifi);
        await _tapKey(tester, 'addCustomMod');
        expect(find.text('Added: WiFiSyncTest.mod'), findsOneWidget);
        expect(find.text('Not from the official release'), findsOneWidget);
        expect(find.text('Your file · 1 KB'), findsOneWidget);
        expect(_ticked(tester, 'custom:WiFiSyncTest.mod'), isTrue);
        expect(find.text('Install 2 mods on the A6400'), findsOneWidget);
        await _tapKey(tester, 'removeCustom-custom:WiFiSyncTest.mod');
        expect(
          find.byKey(const ValueKey('phoneMod-custom:WiFiSyncTest.mod')),
          findsNothing,
        );
        expect(find.text('Install 1 mod on the A6400'), findsOneWidget);
      },
    );

    testWidgets('a camera on the cable, not checked: the bar checks it', (
      tester,
    ) async {
      await _open(
        tester,
        scan: const CameraScan(
          stage: 'not_read',
          usbVendorId: 0x054C,
          usbProductId: 0x0CA8,
        ),
      );
      expect(find.byKey(const ValueKey('installMods')), findsNothing);
      expect(find.byKey(const ValueKey('modsCheckCamera')), findsOneWidget);
      expect(_barNote(tester), 'Read only: nothing is written.');
    });
  });
}
