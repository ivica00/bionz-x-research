import 'package:flutter/painting.dart';

import '../l10n/l10n.dart';
import '../models/mods_models.dart';
import '../models/mods_trials.dart';
import '../models/phone_mods.dart';
import '../onboarding/camera_catalog.dart';
import 'tokens.dart';

export '../models/mods_trials.dart' show testedInSimulationOnly;

/// Where the camera stands for mods, as the camera card says it.
enum ModsPhase {
  checking,
  unavailable,
  offline,

  /// A camera on USB, not checked (yet, or the check stopped).
  attached,
  found,
  blocked,
  unsupported,

  /// Debugger in place, Mod Loader not running.
  helper,
  ready;

  /// null: the first look at the cable has not answered yet.
  static ModsPhase of(ModsCameraStatus? s) {
    if (s == null) return checking;
    return switch (s.state) {
      ModsCameraState.unavailable => unavailable,
      ModsCameraState.offline => offline,
      ModsCameraState.attached => attached,
      ModsCameraState.found => found,
      ModsCameraState.blocked => blocked,
      ModsCameraState.unsupported => unsupported,
      ModsCameraState.ready => s.loaderRunning ? ready : helper,
    };
  }

  Color get color => switch (this) {
    checking || unavailable || offline => LabColors.tick,
    attached || found || helper => LabColors.warning,
    blocked || unsupported => LabColors.danger,
    ready => LabColors.live,
  };
}

/// What a failure's plain sentence may name: the mods it is about, the
/// camera the files are for, and whether anything was written.
class ModsErrorFacts {
  const ModsErrorFacts({
    this.wrote = false,
    this.names = '',
    this.first = '',
    this.second = '',
    this.count = 0,
    this.max = 0,
    this.model = '',
    this.firmware = '',
  });

  final bool wrote;

  /// The mods an install would remove, in plain titles.
  final String names;

  /// Two mods that cannot both be on.
  final String first;
  final String second;

  /// Mods ticked, and how many may be on at once.
  final int count;
  final int max;

  /// The camera the phone's files are for.
  final String model;
  final String firmware;
}

/// The name a person knows a body by, as the Mods tab writes it: "A6400"
/// for the ILCE-6400 (its short name, capitalised), the model code for a
/// body without one.
String modsCameraName(String model) {
  final nick = CameraCatalog.byCode(model)?.nickname;
  if (nick == null || nick.isEmpty) return model;
  return nick[0].toUpperCase() + nick.substring(1);
}

/// "yes" when a French article before [name] is elided ("l'A6400"), for
/// the "vowel" select of the Mods texts; "other" otherwise ("le ZV-E10").
String vowelOf(String name) =>
    RegExp(r'^[AEIOUYÀÂÉÈÊÎÔÛaeiouy]').hasMatch(name) ? 'yes' : 'other';

/// The ILCE-6400A's developer tests, folded in their own group.
const Set<String> devTestModIds = {
  'open_gate_5400_test',
  'rcraw_enable_test',
  'rcraw_w2_probe',
  'photon_bin_6mp',
  'usb_streaming_test',
};

/// Mods tab words that depend on catalog or camera values.
extension ModsText on AppLocalizations {
  String modsHeadline(ModsPhase phase, String? model, {String? stage}) {
    final m = model == null ? modsUnknownModel : modsCameraName(model);
    return switch (phase) {
      ModsPhase.checking => modsChecking,
      ModsPhase.unavailable => modsStateUnavailable,
      ModsPhase.offline => modsStateOffline,
      ModsPhase.attached when stage == 'card_mounted' => modsStateCardMounted,
      ModsPhase.attached => modsStateAttached,
      ModsPhase.found => modsStateFound(m),
      ModsPhase.blocked => modsStateBlocked(m),
      ModsPhase.unsupported => modsStateUnsupported(m),
      ModsPhase.helper => modsStateHelper(m),
      ModsPhase.ready => modsStateReady(m),
    };
  }

  String? modsHint(ModsPhase phase) => switch (phase) {
    ModsPhase.checking => null,
    ModsPhase.unavailable => modsStateUnavailableHint,
    ModsPhase.offline => modsStateOfflineHint,
    ModsPhase.attached => modsStateAttachedHint,
    ModsPhase.found => modsStateFoundHint,
    ModsPhase.blocked => modsStateBlockedHint,
    ModsPhase.unsupported => modsStateUnsupportedHint,
    ModsPhase.helper => modsStateHelperHint,
    ModsPhase.ready => modsStateReadyHint,
  };

  /// The next steps, one per line (none while the first look runs).
  List<String> modsNext(ModsPhase phase) {
    final text = switch (phase) {
      ModsPhase.checking => '',
      ModsPhase.unavailable => modsNextUnavailable,
      ModsPhase.offline => modsNextOffline,
      ModsPhase.attached => modsUsbNextAttached,
      ModsPhase.found => modsNextFound,
      ModsPhase.blocked => modsNextBlocked,
      ModsPhase.unsupported => modsNextUnsupported,
      ModsPhase.helper => modsNextHelper,
      ModsPhase.ready => modsNextReady,
    };
    return text.isEmpty ? const [] : text.split('\n');
  }

  /// [modsHint], said for the phone's own USB check when there is one: why
  /// a plugged-in camera was not checked.
  String? modsHintFor(ModsCameraStatus? s) {
    final phase = ModsPhase.of(s);
    final stage = s?.usb?.stage;
    if (phase == ModsPhase.attached && stage != null && stage != 'not_read') {
      return modsStage(stage);
    }
    return modsHint(phase);
  }

  /// [modsNext], with the line for a camera whose USB helper does not
  /// answer. A check that stopped says what to do in its own sentence.
  List<String> modsNextFor(ModsCameraStatus? s) {
    final phase = ModsPhase.of(s);
    final usb = s?.usb;
    if (phase == ModsPhase.attached && usb != null && usb.stage != 'not_read') {
      return const [];
    }
    return switch (phase) {
      ModsPhase.found when usb != null && !usb.debuggerActive => [
        ...modsNext(phase),
        modsUsbNoAnswerNext,
      ],
      _ => modsNext(phase),
    };
  }

  String loaderValue(ModLoaderState s) => switch (s) {
    ModLoaderState.running => modsValueRunning,
    ModLoaderState.staged => modsValueStaged,
    ModLoaderState.unknown => modsValueUnknown,
    ModLoaderState.none => modsValueStopped,
  };

  /// A mod's plain title; null for one without (a newer catalog mod): the
  /// Mod Manager's title is shown instead.
  String? modTitle(String id) => switch (id) {
    'menu_touch_full' => modTitleMenuTouchFull,
    'arrivederci' => modTitleArrivederci,
    'rear_lcd_60fps' => modTitleRearLcd60fps,
    'mods_tab_look' => modTitleModsTabLook,
    'open_gate_sensor' => modTitleOpenGateSensor,
    'open_gate_32' => modTitleOpenGate32,
    'wifisync' => modTitleWifiSync,
    'film_simulations' => modTitleFilmSimulations,
    'film_post' => modTitleFilmPost,
    'open_gate_5400_test' => modTitleOpenGate5400Test,
    'rcraw_enable_test' => modTitleRcrawEnableTest,
    'rcraw_w2_probe' => modTitleRcrawW2Probe,
    'photon_bin_6mp' => modTitlePhotonBin6mp,
    'usb_streaming_test' => modTitleUsbStreamingTest,
    _ => null,
  };

  /// What a mod does, in plain words; null for a mod without (the
  /// catalog's own summary is shown instead).
  String? modPlain(String id) => switch (id) {
    'menu_touch_full' => modPlainMenuTouchFull,
    'arrivederci' => modPlainArrivederci,
    'rear_lcd_60fps' => modPlainRearLcd60fps,
    'mods_tab_look' => modPlainModsTabLook,
    'open_gate_sensor' => modPlainOpenGateSensor,
    'open_gate_32' => modPlainOpenGate32,
    'wifisync' => modPlainWifiSync,
    'film_simulations' => modPlainFilmSimulations,
    'film_post' => modPlainFilmPost,
    'open_gate_5400_test' => modPlainOpenGate5400Test,
    'rcraw_enable_test' => modPlainRcrawEnableTest,
    'rcraw_w2_probe' => modPlainRcrawW2Probe,
    'photon_bin_6mp' => modPlainPhotonBin6mp,
    'usb_streaming_test' => modPlainUsbStreamingTest,
    _ => null,
  };

  /// The catalog's warning in plain words, when there is one.
  String? modWarning(String id) => switch (id) {
    'arrivederci' => modWarnArrivederci,
    'open_gate_sensor' => modWarnOpenGateSensor,
    'open_gate_32' => modWarnOpenGate32,
    'wifisync' => modWarnWifiSync,
    'film_simulations' => modWarnFilmSimulations,
    'film_post' => modWarnFilmPost,
    _ => null,
  };

  /// "Good to know" for a mod without a catalog warning, or the plain form
  /// of a developer test's warning.
  String? modKnow(String id) => switch (id) {
    'mods_tab_look' => modKnowModsTabLook,
    'open_gate_5400_test' => modKnowOpenGate5400Test,
    'rcraw_enable_test' => modKnowRcrawEnableTest,
    'rcraw_w2_probe' => modKnowRcrawW2Probe,
    'photon_bin_6mp' => modKnowPhotonBin6mp,
    'usb_streaming_test' => modKnowUsbStreamingTest,
    _ => null,
  };

  /// The plain warning for [id], or the one of the phone's file for this
  /// build when it has its own ([PhoneModPin.warning]: the 8.2.5.7
  /// Arrivederci changes the tone curve only and saves nothing).
  String? modWarningFor(String id, PhoneModPin? pin) {
    final own = pin?.warning;
    if (own == null) return modWarning(id);
    return switch (id) {
      'arrivederci' => modWarnArrivederciCurveOnly,
      _ => own,
    };
  }

  /// The short warning a row and the plan show: the plain warning, else
  /// the plain "good to know", else the Mod Manager's own (translated).
  String? modShortWarning(CatalogMod m, {PhoneModPin? pin}) =>
      modWarningFor(m.id, pin) ?? modKnow(m.id) ?? m.warningIn(localeName);

  /// How well a mod is tested, in human words, from the catalog's status
  /// and [testedInSimulationOnly] (which wins over "Works, less tested").
  List<String> modTestLevels(
    CatalogMod m,
    ModManagerUi ui, {
    PhoneModPin? pin,
  }) {
    final simulation = testedInSimulationOnly(m, pin: pin);
    return switch (m.status) {
      ModStatus.experimental => [
        modsStatusExperimental,
        if (simulation) modsStatusSimulation,
      ],
      ModStatus.other => [
        ui.status(m.statusKey, localeName),
        if (simulation) modsStatusSimulation,
      ],
      _ when simulation => [modsStatusSimulation],
      ModStatus.verified => [modsStatusVerified],
      ModStatus.usable => [modsStatusUsable],
    };
  }

  /// A row's test line for [trial] on a [model] (its display name); null
  /// when nothing says how it was tried.
  String? modTrialLine(ModTrial? trial, String model) => switch (trial) {
    ModTrial.camera => modsTriedReal(model),
    ModTrial.simulation => modsTriedSimulation,
    null => null,
  };

  /// The plain sentence of a refusal or a failure, chosen by the native
  /// side's stable code (ModsErrors.kt); the raw text stays folded.
  String modsErrorText(String code, ModsErrorFacts f) => switch (code) {
    'not_read' => modsErrNotRead,
    'not_ready' => modsErrNotReady,
    'busy' => modsErrBusy,
    'no_loader' => modsErrNoLoader,
    'loader_not_published' => phoneModsNoLoader(modsCameraName(f.model)),
    'plan_not_shown' => modsErrPlanNotShown,
    'other_camera' => modsErrOtherCamera,
    'card_mounted' => modsErrCardMounted,
    'no_permission' => modsErrNoPermission,
    'open_failed' => modsErrOpenFailed,
    'usb_lost' => f.wrote ? modsErrUsbWrote : modsErrUsbNothing,
    'unplugged' => modsErrUnplugged(f.wrote ? 'yes' : 'no'),
    'camera_changed' => modsErrCameraChanged,
    'needs_computer' => modsErrNeedsComputer,
    'identity' => phoneModsIdentityUnconfirmed(
      modsCameraName(f.model),
      f.firmware,
    ),
    'no_room' => modsErrNoRoom,
    'memory_full' => modsErrMemoryFull,
    'not_ram' => modsErrNotRam(f.wrote ? 'yes' : 'no'),
    'airplane' => modsErrAirplane,
    'mod_on_before' => modsErrModOnBefore(f.names),
    'mod_on_mid' => modsErrModOnMid(f.names),
    'unknown_state' => modsErrUnknownState,
    'file_check' => modsErrFileCheck,
    'reload' => modsErrReload,
    'exclusive' => modsErrExclusive(f.first, f.second),
    'too_many' => modsErrTooMany(f.count, f.max),
    'wrong_model' => modsErrWrongModel,
    'no_camera' => modsErrNoCamera,
    'unsupported' => modsErrUnsupported,
    'usb_mode' => modsStage('unsupported_mode'),
    'nothing_to_do' => phoneModsNothingToDo,
    _ => modsErrGeneric,
  };

  /// Why a custom .mod was not added, chosen by the native side's code.
  String modsImportRefusal(String? code) => switch (code) {
    'not_mod' => phoneModsRefusedNotMod,
    'name' => phoneModsRefusedName,
    'reserved' => phoneModsRefusedReserved,
    'computer_only' => phoneModsRefusedComputerOnly,
    'read' => phoneModsRefusedRead,
    'no_picker' => phoneModsNoPicker,
    _ => phoneModsRefusedInvalid,
  };
}

/// "Installation impossible pour l'instant : cet appareil…": a sentence
/// placed after a colon starts in lower case (a model name stays as is).
String afterColon(String sentence) {
  if (sentence.length < 2) return sentence;
  final a = sentence[0], b = sentence[1];
  final upperFirst = a.toUpperCase() == a && a.toLowerCase() != a;
  final lowerSecond = b.toLowerCase() == b && b.toUpperCase() != b;
  return upperFirst && lowerSecond
      ? a.toLowerCase() + sentence.substring(1)
      : sentence;
}

/// Verified in green, usable in ink, experimental or simulation in amber.
Color modTestColor(CatalogMod m, {PhoneModPin? pin}) {
  if (m.status == ModStatus.experimental || m.status == ModStatus.other) {
    return LabColors.warning;
  }
  if (testedInSimulationOnly(m, pin: pin)) return LabColors.warning;
  return m.status == ModStatus.verified ? LabColors.live : LabColors.ink;
}

/// "open_gate" -> "Open Gate".
String exclusiveGroupName(String group) => group
    .split('_')
    .where((w) => w.isNotEmpty)
    .map((w) => w[0].toUpperCase() + w.substring(1))
    .join(' ');
