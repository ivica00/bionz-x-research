import 'dart:async';
import 'dart:io';

import 'package:bionz_look_lab/l10n/l10n.dart';
import 'package:bionz_look_lab/models/mods_models.dart';
import 'package:bionz_look_lab/models/mods_trials.dart';
import 'package:bionz_look_lab/models/phone_mods.dart';
import 'package:bionz_look_lab/screens/mods_tab.dart';
import 'package:bionz_look_lab/services/mods_bridge.dart';
import 'package:bionz_look_lab/ui/mods_labels.dart';
import 'package:bionz_look_lab/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _phone = Size(393, 852);
const _unfolded = Size(932, 704);

/// The Mods tab on its own, on a phone unless [size] says otherwise.
Future<ModsController> _pumpMods(
  WidgetTester tester, {
  ModsBridge? bridge,
  String language = 'en',
  Size size = _phone,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = ModsController(bridge ?? FakeModsBridge.noCamera());
  addTearDown(controller.dispose);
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
  return controller;
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _dismiss(WidgetTester tester) async {
  await tester.tapAt(const Offset(10, 10));
  await tester.pumpAndSettle();
}

Finder _key(String k) => find.byKey(ValueKey(k));

Finder _in(String key, Finder matching) =>
    find.descendant(of: _key(key), matching: matching);

String _barNote(WidgetTester tester) =>
    tester.widget<Text>(_key('modsBarNote')).data!;

bool _enabled(WidgetTester tester, String key) =>
    tester.widget<FilledButton>(_key(key)).onPressed != null;

/// Every text on screen, for words that must never show.
Iterable<String> _texts(WidgetTester tester) => [
  for (final t in tester.widgetList<Text>(find.byType(Text)))
    t.data ?? t.textSpan?.toPlainText() ?? '',
];

/// The committed catalog, as tool/gen_mods_catalog.py wrote it.
ModsCatalog _catalog() =>
    ModsCatalog.fromJson(File(ModsCatalog.assetPath).readAsStringSync());

PhoneModsManifest _manifest() => PhoneModsManifest.fromJson(
  File(PhoneModsManifest.assetPath).readAsStringSync(),
);

/// [FakeModsBridge.ready] read at another build.
ModsCameraStatus _readyAt(String? build) {
  final ready = FakeModsBridge.ready().status;
  final usb = ready.usb!;
  final facts = usb.camera!;
  return ModsCameraStatus(
    state: ready.state,
    model: ready.model,
    firmware: ready.firmware,
    loader: ready.loader,
    stagedMods: ready.stagedMods,
    usb: CameraScan(
      stage: usb.stage,
      usbVendorId: usb.usbVendorId,
      usbProductId: usb.usbProductId,
      detect: usb.detect,
      installReady: true,
      camera: CameraFacts(
        identityRead: true,
        model: facts.model,
        modelCode: facts.modelCode,
        firmware: facts.firmware,
        target: facts.target,
        hasCatalog: true,
        build: build,
        buildStatus: build == null ? BuildStatus.unknown : BuildStatus.known,
        fingerprint: build == '8.2.6.0' ? 'e1c5b626' : '0badf00d',
      ),
    ),
  );
}

/// A check that never answers: the bar stays on "Checking the camera".
class _SlowCamera extends ModsBridge {
  final answer = Completer<ModsCameraStatus>();

  @override
  Future<ModsCameraStatus> peek() async =>
      (await FakeModsBridge.plugged().peek());

  @override
  Future<ModsCameraStatus> scanCamera() => answer.future;
}

void main() {
  group('The page: one camera, its mods, a bar at the bottom', () {
    testWidgets('the chip names the camera; How it works is a sheet', (
      tester,
    ) async {
      await _pumpMods(tester);
      expect(_in('modsCameraChip', find.text('A6400')), findsOneWidget);
      expect(_key('chipNotPlugged'), findsOneWidget);
      // The old first block is gone from the page.
      expect(_key('modsCameraCard'), findsNothing);
      for (final gone in [
        'Add features to your camera, from your phone',
        'Choose your mods',
        'Permanent changes',
        'On a computer',
        'How to do it on the computer',
      ]) {
        expect(find.text(gone), findsNothing, reason: gone);
      }
      // Nothing plugged in: no card warning on the page.
      expect(_key('modsAndroidWarning'), findsNothing);
      // One kind of mod for now: no tabs.
      expect(_key('modsSegment-0'), findsNothing);
      await _tap(tester, _key('modsHelp'));
      expect(find.text('How it works'), findsWidgets);
      expect(_key('modsCameraCard'), findsOneWidget);
      expect(find.text('Plug in your camera'), findsOneWidget);
      expect(_key('usbSafetyNotice'), findsOneWidget);
      expect(find.text('Safe by default'), findsOneWidget);
      for (final g in [
        'How mods work',
        'Connect your camera',
        'Camera not found?',
        'Switch mods on and off',
        'Undo and restore',
      ]) {
        expect(find.text(g), findsOneWidget, reason: g);
      }
      await _tap(tester, find.text('Undo and restore'));
      expect(
        find.textContaining('“Restore camera to stock” undoes all'),
        findsOneWidget,
      );
      expect(find.byType(Checkbox), findsNothing);
    });

    testWidgets('nothing plugged in: the list, and the bar asks to plug in', (
      tester,
    ) async {
      await _pumpMods(tester);
      expect(find.text('Available for your A6400'), findsOneWidget);
      expect(
        find.text(
          'They go away when the camera turns off.',
        ),
        findsOneWidget,
      );
      // The build is not known yet: a mod made for one version says so.
      expect(
        _in(
          'mod-mods_tab_look',
          find.text(
            'For version 8.2.6.0 only.',
          ),
        ),
        findsOneWidget,
      );
      // The smoother screen has a file for both versions.
      expect(
        _in('mod-rear_lcd_60fps', find.textContaining('For version')),
        findsNothing,
      );
      // Nothing ticked by default: the Mac's catalog sets no default since
      // #1188.
      expect(find.text('Install on the A6400'), findsOneWidget);
      expect(_enabled(tester, 'installMods'), isFalse);
      expect(_barNote(tester), 'Plug in the camera to install.');
    });

    testWidgets('plugged in, not checked: the warning, then Check the camera', (
      tester,
    ) async {
      final bridge = FakeModsBridge.plugged();
      await _pumpMods(tester, bridge: bridge);
      expect(_key('chipPlugged'), findsOneWidget);
      expect(
        _in(
          'modsAndroidWarning',
          find.text(
            'If Android offers to “set up” the card, refuse: it would erase '
            'your photos.',
          ),
        ),
        findsOneWidget,
      );
      expect(find.text('Check the camera'), findsOneWidget);
      expect(_barNote(tester), 'Read only: nothing is written.');
      final before = bridge.scans;
      await _tap(tester, _key('modsCheckCamera'));
      expect(bridge.scans, before + 1);
    });

    testWidgets('checking: the bar says not to unplug', (tester) async {
      final camera = _SlowCamera();
      final c = await _pumpMods(tester, bridge: camera);
      unawaited(c.scan());
      await tester.pump();
      expect(_barNote(tester), "Checking the camera. Don't unplug it.");
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(_enabled(tester, 'modsCheckCamera'), isFalse);
      camera.answer.complete(await FakeModsBridge.ready().scanCamera());
      await tester.pumpAndSettle();
      expect(find.text('Install 1 mod on the A6400'), findsOneWidget);
      expect(_in('modsCameraChip', find.text('A6400 · 8.2.5.7')), findsOne);
    });

    testWidgets('a card Android opened: refused, said in full', (tester) async {
      await _pumpMods(tester, bridge: FakeModsBridge.cardMounted());
      expect(
        _in('modsCardMounted', find.text("Eject the camera's card first")),
        findsOneWidget,
      );
      expect(find.textContaining('it would format the card'), findsOneWidget);
      expect(_key('modsAndroidWarning'), findsNothing);
      expect(_key('modsCheckCamera'), findsOneWidget);
    });

    testWidgets('other stops: what to do, with the card warning', (
      tester,
    ) async {
      await _pumpMods(
        tester,
        bridge: FakeModsBridge(
          const ModsCameraStatus(
            state: ModsCameraState.attached,
            usb: CameraScan(
              stage: 'permission_denied',
              usbVendorId: 0x054C,
              usbProductId: 0x0CA8,
            ),
          ),
        ),
      );
      expect(
        _in(
          'modsStopped',
          find.text(
            'USB access was refused. Unplug the camera, plug it back in, and '
            'choose OK when Android asks.',
          ),
        ),
        findsOneWidget,
      );
      expect(_key('modsAndroidWarning'), findsOneWidget);
    });

    testWidgets('the one-time setup first: a short notice and how to do it', (
      tester,
    ) async {
      await _pumpMods(tester, bridge: FakeModsBridge.withoutDebugger());
      expect(
        _in(
          'modsNeedsSetup',
          find.text('A6400: a one-time setup first, on a computer'),
        ),
        findsOneWidget,
      );
      expect(_enabled(tester, 'installMods'), isFalse);
      expect(
        _barNote(tester),
        "Can't install now: this camera first needs the one-time setup, done "
        'from a computer with the Mod Manager.',
      );
      await _tap(tester, _key('modsNoticeLink'));
      expect(_key('modsComputerStep'), findsOneWidget);
      expect(find.textContaining('“Guided Setup” → “Install'), findsOne);
    });

    testWidgets('ready: what is ready, how it was tried, what is not and why', (
      tester,
    ) async {
      await _pumpMods(tester, bridge: FakeModsBridge.ready());
      expect(_in('modsCameraChip', find.text('A6400 · 8.2.5.7')), findsOne);
      expect(find.text('Available for your A6400'), findsOneWidget);
      expect(
        _in('mod-menu_touch_full', find.text('Tried on a real A6400')),
        findsOneWidget,
      );
      expect(
        _in('mod-open_gate_sensor', find.text('Only tried in simulation')),
        findsOneWidget,
      );
      // 8.2.5.7 has the smoother screen too (the 8.2.6.0 file, same code),
      // run once on a real camera (owner's observation).
      expect(_key('phoneMod-rear_lcd_60fps'), findsOneWidget);
      expect(
        _in('mod-rear_lcd_60fps', find.text('Tried on a real A6400')),
        findsOneWidget,
      );
      // Arrivederci's 8.2.5.7 file: the tone curve only, emulator only.
      expect(_key('phoneMod-arrivederci'), findsOneWidget);
      expect(
        _in('mod-arrivederci', find.text('Only tried in simulation')),
        findsOneWidget,
      );
      expect(find.text('Not yet for your A6400'), findsOneWidget);
      for (final (id, why) in [
        (
          'mods_tab_look',
          'Exists for version 8.2.6.0, not yet for your version 8.2.5.7.',
        ),
      ]) {
        expect(_in('mod-$id', find.text(why)), findsOneWidget, reason: id);
        expect(_key('phoneMod-$id'), findsNothing, reason: id);
      }
      expect(find.text('Install 1 mod on the A6400'), findsOneWidget);
      expect(_enabled(tester, 'installMods'), isTrue);
      expect(_barNote(tester), 'Nothing is written before you confirm.');
      // The whole row ticks.
      await _tap(tester, find.text('Open Gate video, step 1'));
      expect(find.text('Install 2 mods on the A6400'), findsOneWidget);
      await _tap(tester, _key('phoneMod-menu_touch_full'));
      await _tap(tester, _key('phoneMod-open_gate_sensor'));
      expect(find.text('Install on the A6400'), findsOneWidget);
      expect(_enabled(tester, 'installMods'), isFalse);
      expect(_barNote(tester), 'Tick at least one mod.');
      // No developer words, nor the old "missing" line.
      for (final text in _texts(tester)) {
        for (final word in [
          'SMOD',
          'manifest',
          'build probe',
          'target',
          'Missing from this version',
          'Computer only',
        ]) {
          expect(text, isNot(contains(word)), reason: text);
        }
      }
    });

    testWidgets('a camera the project has no mods for: said, no install bar', (
      tester,
    ) async {
      await _pumpMods(
        tester,
        bridge: FakeModsBridge(
          const ModsCameraStatus(
            state: ModsCameraState.unsupported,
            model: 'ILCE-7M3',
          ),
        ),
      );
      expect(_in('modsCameraChip', find.text('A7 III')), findsOneWidget);
      expect(find.text('No mods yet for your A7 III'), findsOneWidget);
      expect(
        find.text('For now, mods exist for: A6400, A6400A.'),
        findsOneWidget,
      );
      expect(find.byType(Checkbox), findsNothing);
      expect(_key('installMods'), findsNothing);
      expect(_key('ownMods'), findsNothing);
    });

    testWidgets('the ILCE-6400A: one reason for all, nothing to install', (
      tester,
    ) async {
      await _pumpMods(
        tester,
        bridge: FakeModsBridge(
          const ModsCameraStatus(
            state: ModsCameraState.found,
            model: 'ILCE-6400A',
          ),
        ),
      );
      expect(_in('modsCameraChip', find.text('A6400A · 1.01')), findsOne);
      expect(find.text('Available for your A6400A'), findsNothing);
      expect(
        _in(
          'modsNotYet',
          find.text(
            'The phone can\'t install mods on your A6400A yet: use a computer.',
          ),
        ),
        findsOneWidget,
      );
      expect(_key('modWhy-menu_touch_full'), findsNothing, reason: 'said once');
      // No promise that the phone installs after the computer setup.
      expect(_key('modsNeedsSetup'), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      // Nothing to install here: no bar (the list says why).
      expect(_key('installMods'), findsNothing);
      expect(find.text('Developer tests'), findsOneWidget);
      await _tap(tester, find.text('Developer tests'));
      expect(find.text('USB streaming test (simulation only)'), findsOneWidget);
    });

    testWidgets('the chip changes the camera, and the list follows it', (
      tester,
    ) async {
      final c = await _pumpMods(tester, bridge: FakeModsBridge.ready());
      await _tap(tester, _key('modsCameraChip'));
      expect(find.text('Your camera'), findsOneWidget);
      expect(find.text('Version 8.2.5.7'), findsOneWidget);
      expect(find.text('Version 8.2.6.0'), findsOneWidget);
      expect(
        find.text(
          'Both show firmware 2.00. Plug the camera in to know yours.',
        ),
        findsOneWidget,
      );
      expect(
        _in('modsChoice-ILCE-6400 8.2.5.7', find.text('Plugged in')),
        findsOneWidget,
      );
      expect(find.text('No mods yet'), findsOneWidget);
      expect(find.text('ZV-E10'), findsOneWidget);
      await _tap(tester, _key('modsChoice-ILCE-6400 8.2.6.0'));
      expect(c.choice, const ModsChoice('ILCE-6400', '8.2.6.0'));
      expect(_in('modsCameraChip', find.text('A6400 · 8.2.6.0')), findsOne);
      // 8.2.6.0 has the smoother screen, and the Mods tab icon.
      expect(_key('phoneMod-rear_lcd_60fps'), findsOneWidget);
      expect(_key('phoneMod-mods_tab_look'), findsOneWidget);
      expect(
        _in('mod-rear_lcd_60fps', find.text('Only tried in simulation')),
        findsOneWidget,
      );
      // The camera plugged in is another version: nothing is installed on it.
      expect(_enabled(tester, 'installMods'), isFalse);
      expect(
        _barNote(tester),
        'Plugged in: A6400 · 8.2.5.7. Choose it at the top to install.',
      );
      // A body without mods.
      await _tap(tester, _key('modsCameraChip'));
      await _tap(tester, _key('modsChoice-ZV-E10'));
      expect(find.text('No mods yet for your ZV-E10'), findsOneWidget);
      // A new check follows the camera plugged in again.
      await c.scan();
      await tester.pumpAndSettle();
      expect(c.choice, const ModsChoice('ILCE-6400', '8.2.5.7'));
      expect(_enabled(tester, 'installMods'), isTrue);
    });

    testWidgets('a build the phone does not know: no file made for one', (
      tester,
    ) async {
      await _pumpMods(tester, bridge: FakeModsBridge(_readyAt(null)));
      expect(
        _in('modsCameraChip', find.text('A6400 · unknown version')),
        findsOne,
      );
      expect(find.text('Available for your A6400'), findsNothing);
      expect(
        _in(
          'mod-menu_touch_full',
          find.text(
            'Made for version 8.2.5.7, 8.2.6.0: your camera\'s version wasn\'t recognized.',
          ),
        ),
        findsOneWidget,
      );
      expect(_key('installMods'), findsNothing);
      await _tap(tester, _key('modsCameraChip'));
      await _tap(tester, _key('modsChoice-ILCE-6400 8.2.5.7'));
      // Picking a version does not let a file reach a camera not read so.
      expect(_enabled(tester, 'installMods'), isFalse);
    });

    testWidgets('unfolded: one centred column, the same content', (
      tester,
    ) async {
      await _pumpMods(tester, bridge: FakeModsBridge.ready(), size: _unfolded);
      final chip = tester.getRect(_key('modsCameraChip'));
      final list = tester.getRect(find.text('Available for your A6400'));
      expect(chip.right, greaterThan(list.left + 300));
      expect(_key('installMods'), findsOneWidget);
      expect(_key('modsHelp'), findsOneWidget);
    });

    testWidgets('blocked, and a USB port the phone cannot use', (tester) async {
      final bridge = FakeModsBridge(
        const ModsCameraStatus(
          state: ModsCameraState.blocked,
          model: 'ILCE-6400',
          firmware: '1.00',
        ),
      );
      final c = await _pumpMods(tester, bridge: bridge);
      expect(
        find.text("Mods can't be installed on this A6400"),
        findsOneWidget,
      );
      bridge.status = ModsCameraStatus.unavailable;
      await c.scan();
      await tester.pumpAndSettle();
      expect(
        _in(
          'modsUsbUnavailable',
          find.text('The phone could not use its USB port'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('How it works: the camera card and the technical details', (
      tester,
    ) async {
      await _pumpMods(tester, bridge: FakeModsBridge.ready());
      await _tap(tester, _key('modsHelp'));
      expect(find.text('A6400 is ready'), findsOneWidget);
      expect(find.text('On the camera now: Touch menus'), findsOneWidget);
      expect(find.text('Internal build'), findsNothing, reason: 'folded');
      await _tap(tester, _key('modsTechDetails'));
      for (final (label, value) in [
        ('Model', 'ILCE-6400'),
        ('Internal build', '8.2.5.7'),
        ('Mod loader', 'Running'),
        (
          "Phone's mod files",
          'ILCE-6400 · firmware 2.00 · internal build 8.2.5.7',
        ),
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
        expect(find.text(value), findsWidgets, reason: label);
      }
      expect(find.text('Full log'), findsOneWidget);
    });

    testWidgets("a mod's sheet: what it does, how it was tried, why not", (
      tester,
    ) async {
      await _pumpMods(tester, bridge: FakeModsBridge.ready());
      await _tap(tester, _key('modInfo-open_gate_sensor'));
      final sheet = _key('modSheet-open_gate_sensor');
      Finder inSheet(Finder f) => find.descendant(of: sheet, matching: f);
      for (final heading in [
        'What it does',
        'Good to know',
        'How well it is tested',
      ]) {
        expect(inSheet(find.text(heading)), findsOneWidget, reason: heading);
      }
      expect(
        inSheet(find.text('Experimental · Only tried in simulation')),
        findsOneWidget,
      );
      expect(inSheet(find.textContaining('Emulator-verified')), findsNothing);
      await _tap(tester, inSheet(_key('modMacFold')));
      expect(inSheet(find.textContaining('Emulator-verified')), findsWidgets);
      await _tap(tester, _key('modSheetTick'));
      expect(find.text('Install 2 mods on the A6400'), findsOneWidget);
      // A mod not ready here: why, first.
      await _tap(tester, find.text('Mods tab icon'));
      expect(
        find.descendant(
          of: _key('modSheet-mods_tab_look'),
          matching: find.text(
            'Exists for version 8.2.6.0, not yet for your version 8.2.5.7.',
          ),
        ),
        findsOneWidget,
      );
      expect(_key('modSheetTick'), findsNothing);
      await _dismiss(tester);
    });

    testWidgets('your own .mod file: one row, for the camera on screen', (
      tester,
    ) async {
      await _pumpMods(tester, bridge: FakeModsBridge.ready());
      expect(_in('ownMods', find.text('Add my own .mod file')), findsOneWidget);
      expect(
        _in('ownMods', find.text('Only a file made for your A6400 · 8.2.5.7.')),
        findsOneWidget,
      );
      expect(_in('addCustomMod', find.text('Choose')), findsOneWidget);
    });

    testWidgets('French, with « vous », as the rest of the app', (
      tester,
    ) async {
      await _pumpMods(tester, bridge: FakeModsBridge.ready(), language: 'fr');
      expect(find.text('Disponibles pour votre A6400'), findsOneWidget);
      expect(find.text('Pas encore pour votre A6400'), findsOneWidget);
      // Menu Touch Full, WiFiSync and Rear LCD 60fps.
      expect(find.text('Essayé sur un vrai A6400'), findsNWidgets(3));
      // The two Open Gate steps and Arrivederci (8.2.5.7, tone curve only).
      expect(find.text('Essayé en simulation seulement'), findsNWidgets(3));
      expect(
        find.text(
          'Existe pour la version 8.2.6.0, pas encore pour votre '
          'version 8.2.5.7.',
        ),
        findsOneWidget,
      );
      // Arrivederci's 8.2.5.7 file is installable: no computer-only line.
      expect(
        find.text(
          'Garde un réglage après l\'extinction : pas encore sur le téléphone.',
        ),
        findsNothing,
      );
      expect(find.text("Installer 1 mod sur l'A6400"), findsOneWidget);
      expect(_barNote(tester), "Rien n'est écrit avant votre confirmation.");
      expect(find.text('Ajouter mon propre fichier .mod'), findsOneWidget);
      expect(find.text('Comment ça marche ›'), findsOneWidget);
      for (final text in _texts(tester)) {
        expect(text, isNot(matches(RegExp(r"\b(tu|ton|ta|tes)\b"))));
      }
    });
  });

  group('Words', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final fr = lookupAppLocalizations(const Locale('fr'));

    test('every mod of both bodies has its plain words, EN and FR', () {
      for (final t in _catalog().targets) {
        for (final l in [en, fr]) {
          for (final m in t.mods) {
            expect(l.modTitle(m.id), isNotNull, reason: '${t.model} ${m.id}');
            expect(l.modPlain(m.id), isNotNull, reason: '${t.model} ${m.id}');
            if (m.warning != null) {
              expect(
                l.modShortWarning(m),
                isNot(m.warning),
                reason: '${t.model} ${m.id}: plain, not the computer text',
              );
            }
          }
        }
      }
    });

    test('a body is named as people know it, with its French article', () {
      expect(modsCameraName('ILCE-6400'), 'A6400');
      expect(modsCameraName('ILCE-6400A'), 'A6400A');
      expect(modsCameraName('ILCE-7M3'), 'A7 III');
      expect(modsCameraName('ZV-E10'), 'ZV-E10');
      expect(modsCameraName('DSC-RX100'), 'DSC-RX100');
      expect(
        fr.phoneModsInstallOn(2, 'A6400', vowelOf('A6400')),
        "Installer 2 mods sur l'A6400",
      );
      expect(
        fr.phoneModsInstallOn(1, 'ZV-E10', vowelOf('ZV-E10')),
        'Installer 1 mod sur le ZV-E10',
      );
      expect(fr.phoneModsInstallOn(0, 'A6400', 'yes'), "Installer sur l'A6400");
      expect(
        en.phoneModsInstallOn(1, 'A6400', 'yes'),
        'Install 1 mod on the A6400',
      );
    });

    test('the trial table restates the catalog and the phone files', () {
      final catalog = _catalog();
      final manifest = _manifest();
      for (final MapEntry(key: (targetId, build, id), value: trial)
          in modTrials.entries) {
        final t = catalog.targets.firstWhere((t) => t.targetId == targetId);
        final mod = t.mods.firstWhere((m) => m.id == id);
        final phone = manifest.target(targetId)!;
        final pin = phone.pin(id, build);
        expect(pin?.available, isTrue, reason: '$targetId $build $id');
        final simulation = testedInSimulationOnly(mod, pin: pin);
        expect(
          simulation,
          trial == ModTrial.simulation,
          reason: '$targetId $build $id',
        );
        if (trial == ModTrial.camera) {
          // "verified", or a target note naming a real-camera trial on
          // this build ("Tried on a real ILCE-6400 (8.2.5.7)").
          final noteSaysCamera =
              mod.targetNote.contains('Tried on a real') &&
              build.isNotEmpty &&
              mod.targetNote.contains('($build)');
          expect(
            mod.status == ModStatus.verified || noteSaysCamera,
            isTrue,
            reason: '$targetId $build $id',
          );
        }
      }
      // Without a line, never "tried on a real camera".
      final mtf = catalog
          .forModel('ILCE-6400')!
          .mods
          .firstWhere((m) => m.id == 'menu_touch_full');
      expect(modTrialFor('ilce_6400', '9.9.9.9', mtf), isNull);
    });

    test(
      '"Only tried in simulation" only when the catalog or the file says',
      () {
        final t = _catalog().forModel('ILCE-6400')!;
        CatalogMod mod(String id) => t.mods.firstWhere((m) => m.id == id);
        const ui = ModManagerUi();
        expect(en.modTestLevels(mod('menu_touch_full'), ui), [
          'Tried on a real camera',
        ]);
        // The catalog line names a real-camera trial, no emulator word.
        expect(en.modTestLevels(mod('rear_lcd_60fps'), ui), [
          'Works, less tested',
        ]);
        expect(
          en.modTestLevels(
            mod('open_gate_sensor'),
            ui,
          ),
          contains('Only tried in simulation'),
        );
        expect(en.modTestLevels(mod('arrivederci'), ui), [
          'Works, less tested',
        ]);
        const pin = PhoneModPin(
          id: 'x',
          filename: 'x.mod',
          available: true,
          version: '8.2.5.7 port, emulator only, repository f958fd4e',
        );
        expect(testedInSimulationOnly(mod('arrivederci'), pin: pin), isTrue);
        expect(testedInSimulationOnly(mod('menu_touch_full')), isFalse);
      },
    );

    test('every native code has its own plain sentence, EN and FR', () {
      // The codes ModsErrors.kt sends, read from the source itself.
      final kotlin = File(
        'android/app/src/main/kotlin/com/bionz/looklab/mods/ModsErrors.kt',
      ).readAsStringSync();
      final codes = {
        for (final m in RegExp(
          r'^\s+"([a-z_]+)" to \{',
          multiLine: true,
        ).allMatches(kotlin))
          m[1]!,
        // The app's own.
        'not_ready', 'busy', 'nothing_to_do',
      };
      expect(codes, containsAll(['card_mounted', 'identity', 'not_ram']));
      const facts = ModsErrorFacts(model: 'ILCE-6400', firmware: '2.00');
      for (final l in [en, fr]) {
        for (final code in codes) {
          expect(
            l.modsErrorText(code, facts),
            isNot(l.modsErrGeneric),
            reason: code,
          );
        }
        expect(l.modsErrorText('something new', facts), l.modsErrGeneric);
      }
      expect(
        en.modsErrorText('identity', facts),
        startsWith('Could not confirm the A6400'),
      );
      expect(
        en.modsErrorText('usb_lost', const ModsErrorFacts(wrote: true)),
        en.modsErrUsbWrote,
      );
      expect(
        en.modsErrorText('usb_lost', const ModsErrorFacts()),
        en.modsErrUsbNothing,
      );
      expect(
        fr.modsErrorText('unplugged', const ModsErrorFacts(wrote: true)),
        contains('pour effacer ce qui a été copié'),
      );
      for (final code in [
        'not_mod',
        'name',
        'reserved',
        'computer_only',
        'read',
        'no_picker',
        'invalid',
      ]) {
        expect(en.modsImportRefusal(code), isNotEmpty, reason: code);
      }
    });

    test('a sentence after a colon starts in lower case, a model stays', () {
      expect(afterColon('Cet appareil a besoin'), 'cet appareil a besoin');
      expect(afterColon('ILCE-6400 is ready'), 'ILCE-6400 is ready');
    });

    test('no "memory" in the Mods words, and the USB guide says Mass '
        'Storage', () {
      for (final l in [en, fr]) {
        for (final text in [
          l.modsTabUntilOff,
          l.modsAvailableNote,
          l.modsSafeBody,
          l.guideHowBody,
          l.guideSwitchBody,
          l.modsNextReady,
          l.phoneModsRemoveTitle(1),
        ]) {
          expect(text.toLowerCase(), isNot(contains('memory only')));
          expect(text.toLowerCase(), isNot(contains('mémoire seule')));
          expect(text, isNot(contains("de l'appareil en mémoire")));
        }
      }
      expect(en.modsNextOffline, contains('Mass Storage'));
      expect(fr.modsNextOffline, contains('Stockage de masse'));
      expect(fr.modsNextOffline, contains('MENU → Réglage →'));
      expect(en.modsNextOffline, isNot(contains('Auto')));
      expect(en.modsNextHelper, isNot(contains('coming next')));
      expect(fr.modsStateUnavailableHint, isNot(contains('bientôt')));
    });
  });
}
