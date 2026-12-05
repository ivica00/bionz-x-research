import 'dart:convert';

import 'package:flutter/services.dart';

import 'usb_scan.dart';

/// Where a pinned mod file comes from: a release asset or a file of the
/// repository at a pinned commit (tool/fetch_mods.py).
class ModSource {
  const ModSource({
    required this.kind,
    required this.repository,
    required this.url,
    this.tag,
    this.asset,
    this.commit,
    this.path,
  });

  final String kind;
  final String repository;
  final String url;
  final String? tag;
  final String? asset;
  final String? commit;
  final String? path;

  /// "mlv2-layout-build-5 / MenuTouchFull.mod" or "mods/... @ f958fd4e".
  String get label {
    final c = commit;
    if (kind == 'release') return '$tag / $asset';
    return c == null || c.length < 8 ? '$path' : '$path @ ${c.substring(0, 8)}';
  }

  factory ModSource.fromMap(Map<String, dynamic> m) => ModSource(
    kind: m['kind'] as String? ?? '',
    repository: m['repository'] as String? ?? '',
    url: m['url'] as String? ?? '',
    tag: m['tag'] as String?,
    asset: m['asset'] as String?,
    commit: m['commit'] as String?,
    path: m['path'] as String?,
  );
}

/// One catalog mod as assets/mods/phone_mods.json pins it for one camera
/// target and build: the published file (size, SHA-256, source), or why
/// there is none.
class PhoneModPin {
  const PhoneModPin({
    required this.id,
    required this.filename,
    required this.available,
    this.size,
    this.sha256,
    this.version,
    this.smodVersion,
    this.note,
    this.source,
    this.reason,
    this.warning,
    this.computerOnly = false,
  });

  final String id;
  final String filename;

  /// A file is published for this target and build.
  final bool available;

  /// Published, but left to the computer for now (the reason says why).
  final bool computerOnly;
  final int? size;
  final String? sha256;
  final String? version;
  final int? smodVersion;

  /// A phone-only fact about the file ("Not run from the phone on ... yet").
  final String? note;
  final ModSource? source;

  /// Why not, when not [available].
  final String? reason;

  /// The file's own warning, replacing the catalog's for this build (the
  /// 8.2.5.7 Arrivederci: tone curve only, nothing saved at power-off).
  final String? warning;
}

/// One build's file of a catalog mod, or why there is none.
class PhoneModFile {
  const PhoneModFile({
    required this.build,
    required this.available,
    this.size,
    this.sha256,
    this.version,
    this.smodVersion,
    this.note,
    this.source,
    this.reason,
    this.warning,
  });

  final String build;
  final bool available;
  final int? size;
  final String? sha256;
  final String? version;
  final int? smodVersion;
  final String? note;
  final ModSource? source;
  final String? reason;
  final String? warning;

  factory PhoneModFile.fromMap(Map<String, dynamic> m) => PhoneModFile(
    build: m['build'] as String? ?? '',
    available: m['available'] == true,
    size: (m['size'] as num?)?.toInt(),
    sha256: m['sha256'] as String?,
    version: m['version'] as String?,
    smodVersion: (m['smod_version'] as num?)?.toInt(),
    note: m['note'] as String?,
    source: m['source'] is Map
        ? ModSource.fromMap((m['source'] as Map).cast<String, dynamic>())
        : null,
    reason: m['reason'] as String?,
    warning: m['warning'] as String?,
  );
}

/// A catalog mod of one target, with its file per build.
class PhoneModEntry {
  const PhoneModEntry({
    required this.id,
    required this.filename,
    this.computerOnly = false,
    this.reason,
    this.files = const [],
  });

  final String id;
  final String filename;
  final bool computerOnly;

  /// Why it stays on the computer, when [computerOnly].
  final String? reason;
  final List<PhoneModFile> files;

  PhoneModFile? file(String build) =>
      files.where((f) => f.build == build).firstOrNull;

  /// The builds with a published file, in the manifest's order.
  List<String> get builds => [
    for (final f in files)
      if (f.available) f.build,
  ];

  factory PhoneModEntry.fromMap(Map<String, dynamic> m) => PhoneModEntry(
    id: m['id'] as String,
    filename: m['filename'] as String? ?? '',
    computerOnly: m['computer_only'] == true,
    reason: m['reason'] as String?,
    files: [
      for (final f in (m['files'] as List? ?? const []))
        PhoneModFile.fromMap((f as Map).cast<String, dynamic>()),
    ],
  );
}

/// One of the Mod Manager's targets the phone serves (ILCE-6400 2.00,
/// ILCE-6400A 1.01): its builds, whether the phone reads which one the
/// camera has, its Mod Loader v2 release, its mods.
class PhoneModsTarget {
  const PhoneModsTarget({
    required this.targetId,
    required this.model,
    required this.firmware,
    required this.builds,
    required this.mods,
    this.buildProbe = false,
    this.loaderRelease,
    this.loaderReason,
  });

  final String targetId;
  final String model;
  final String firmware;
  final List<String> builds;

  /// The phone reads the camera's build (libInfraFsys.so's fingerprint):
  /// the target has several, and a file made for one is sent only to it.
  final bool buildProbe;

  /// Null when no Mod Loader v2 is published for this target ([loaderReason]).
  final String? loaderRelease;
  final String? loaderReason;
  final List<PhoneModEntry> mods;

  PhoneModEntry? entry(String id) => mods.where((m) => m.id == id).firstOrNull;

  /// The build whose files the phone may send: the target's one build, or
  /// the camera's when it was read and is known; null otherwise (never
  /// guessed).
  String? resolve(String? build) {
    if (!buildProbe) return builds.first;
    return build != null && builds.contains(build) ? build : null;
  }

  /// [id] for [build] (see [resolve]); with [anyBuild] and no build read,
  /// the first build that has a file, to show and tick before a scan.
  PhoneModPin? pin(String id, String? build, {bool anyBuild = false}) {
    final e = entry(id);
    if (e == null) return null;
    if (e.computerOnly) {
      return PhoneModPin(
        id: id,
        filename: e.filename,
        available: false,
        computerOnly: true,
        reason: e.reason,
      );
    }
    final b = resolve(build) ?? (anyBuild ? e.builds.firstOrNull : null);
    final f = b == null ? null : e.file(b);
    return PhoneModPin(
      id: id,
      filename: e.filename,
      available: f?.available ?? false,
      size: f?.size,
      sha256: f?.sha256,
      version: f?.version,
      smodVersion: f?.smodVersion,
      note: f?.note,
      source: f?.source,
      reason: f?.reason,
      warning: f?.available == true ? f?.warning : null,
    );
  }

  factory PhoneModsTarget.fromMap(Map<String, dynamic> m) {
    final builds = [for (final b in (m['builds'] as List? ?? const [])) '$b'];
    return PhoneModsTarget(
      targetId: m['target_id'] as String? ?? '',
      model: m['model'] as String? ?? '',
      firmware: m['firmware_version'] as String? ?? '',
      builds: builds.isEmpty ? const [''] : builds,
      buildProbe: m['build_probe'] is Map,
      loaderRelease: m['loader_release'] as String?,
      loaderReason: m['loader_reason'] as String?,
      mods: [
        for (final e in (m['mods'] as List? ?? const []))
          PhoneModEntry.fromMap((e as Map).cast<String, dynamic>()),
      ],
    );
  }
}

/// assets/mods/phone_mods.json: the Mod Manager's targets the phone serves,
/// with every published file per build, written by tool/fetch_mods.py.
class PhoneModsManifest {
  const PhoneModsManifest(this.targets);

  static const String assetPath = 'assets/mods/phone_mods.json';

  final List<PhoneModsTarget> targets;

  /// The target for [model] (the camera's or the catalog's), or null.
  PhoneModsTarget? forModel(String? model) =>
      targets.where((t) => t.model == model).firstOrNull;

  PhoneModsTarget? target(String targetId) =>
      targets.where((t) => t.targetId == targetId).firstOrNull;

  factory PhoneModsManifest.fromJson(String text) {
    final m = (json.decode(text) as Map).cast<String, dynamic>();
    return PhoneModsManifest([
      for (final t in (m['targets'] as List? ?? const []))
        PhoneModsTarget.fromMap((t as Map).cast<String, dynamic>()),
    ]);
  }

  static Future<PhoneModsManifest> load([AssetBundle? bundle]) async {
    final data = await (bundle ?? rootBundle).load(assetPath);
    return PhoneModsManifest.fromJson(utf8.decode(data.buffer.asUint8List()));
  }
}

/// A user-imported .mod, as the Mac's catalog lists custom mods.
class CustomModEntry {
  const CustomModEntry({
    required this.id,
    required this.title,
    required this.filename,
    required this.summary,
    required this.targetNote,
    this.version = 2,
    this.sha256 = '',
    this.autoOn = false,
    this.fileSize = 0,
  });

  final String id;
  final String title;
  final String filename;
  final String summary;
  final String targetNote;
  final int version;
  final String sha256;

  /// The mod switches itself on when Mod Loader loads it (SMOD AUTO_ON).
  final bool autoOn;

  /// The file's size in bytes, as the native parser read it.
  final int fileSize;

  factory CustomModEntry.fromMap(Map<dynamic, dynamic> m) {
    final smod = (m['smod'] as Map?) ?? const {};
    return CustomModEntry(
      id: '${m['id']}',
      title: '${m['title'] ?? m['filename']}',
      filename: '${m['filename']}',
      summary: '${m['summary'] ?? ''}',
      targetNote: '${m['target_note'] ?? ''}',
      version: (smod['version'] as num?)?.toInt() ?? 2,
      sha256: '${smod['sha256'] ?? ''}',
      autoOn: smod['auto_on'] == true,
      fileSize: (smod['file_size'] as num?)?.toInt() ?? 0,
    );
  }
}

/// What the native side knows beyond the manifest: catalog files this build
/// lacks, Mod Loader files that do not match, and the custom mods.
class PhoneModsState {
  const PhoneModsState({
    this.missingFiles = const {},
    this.loaderProblems = const {},
    this.custom = const [],
    this.importedLate,
    this.importErrorLate,
    this.importErrorCodeLate,
  });

  /// Target -> build -> catalog id -> why its file cannot be used from this
  /// app build.
  final Map<String, Map<String, Map<String, String>>> missingFiles;

  /// Target -> why it has no usable Mod Loader v2.
  final Map<String, String> loaderProblems;

  /// Why [id]'s file for [targetId] and [build] is not usable here, or null.
  String? missingFile(String targetId, String build, String id) =>
      missingFiles[targetId]?[build]?[id];
  final List<CustomModEntry> custom;

  /// An import that finished while the app was being recreated: the file
  /// added, or the Mac's reason for refusing it.
  final String? importedLate;
  final String? importErrorLate;

  /// The native side's code of [importErrorLate] (ModsErrors.importCode).
  final String? importErrorCodeLate;

  factory PhoneModsState.fromMap(Map<dynamic, dynamic> m) => PhoneModsState(
    missingFiles: {
      for (final t in ((m['missingFiles'] as Map?) ?? const {}).entries)
        if (t.value is Map)
          '${t.key}': {
            for (final b in (t.value as Map).entries)
              if (b.value is Map)
                '${b.key}': {
                  for (final e in (b.value as Map).entries)
                    '${e.key}': '${e.value}',
                },
          },
    },
    loaderProblems: {
      for (final e in ((m['loaderProblems'] as Map?) ?? const {}).entries)
        '${e.key}': '${e.value}',
    },
    custom: [
      for (final c in (m['custom'] as List? ?? const []))
        CustomModEntry.fromMap(c as Map),
    ],
    importedLate: switch (m['lastImport']) {
      {'added': final Map added} => '${added['filename']}',
      _ => null,
    },
    importErrorLate: switch (m['lastImport']) {
      {'error': final String error} => error,
      _ => null,
    },
    importErrorCodeLate: switch (m['lastImport']) {
      {'error_code': final String code} => code,
      _ => null,
    },
  );
}

/// One mod in a plan list (plan_install()'s entries).
class PlannedMod {
  const PlannedMod(this.id, this.title, this.filename);

  final String id;
  final String title;
  final String filename;

  factory PlannedMod.fromMap(Map<dynamic, dynamic> m) => PlannedMod(
    '${m['id'] ?? ''}',
    '${m['title'] ?? m['filename']}',
    '${m['filename']}',
  );
}

/// The preview of an install: plan_install()'s answer for the mods switched
/// on and the last camera read, plus what only the phone cannot do.
class ModPlanPreview {
  const ModPlanPreview({
    this.hasChanges = false,
    this.blockingErrors = const [],
    this.warnings = const [],
    this.requiresConfirmation = false,
    this.add = const [],
    this.update = const [],
    this.keep = const [],
    this.remove = const [],
    this.phoneBlockers = const [],
    this.keptFromComputer = const [],
    this.blockingErrorCodes = const [],
    this.phoneBlockerCodes = const [],
  });

  /// Staged from the computer, mods the phone cannot install: kept, not removed.
  final List<String> keptFromComputer;

  final bool hasChanges;
  final List<String> blockingErrors;
  final List<String> warnings;
  final bool requiresConfirmation;
  final List<PlannedMod> add;
  final List<PlannedMod> update;
  final List<PlannedMod> keep;

  /// File names switched off that are in the camera's memory.
  final List<String> remove;
  final List<String> phoneBlockers;

  /// The native side's stable codes of [blockingErrors] and [phoneBlockers]
  /// (ModsErrors.kt), in the same order; missing ones read as "generic".
  final List<String> blockingErrorCodes;
  final List<String> phoneBlockerCodes;

  /// Why this cannot be installed now, first the Mac's own reasons.
  List<String> get blockers => [...blockingErrors, ...phoneBlockers];

  /// The code of each of [blockers].
  List<String> get blockerCodes {
    String at(List<String> codes, int i) =>
        i < codes.length ? codes[i] : 'generic';
    return [
      for (var i = 0; i < blockingErrors.length; i++) at(blockingErrorCodes, i),
      for (var i = 0; i < phoneBlockers.length; i++) at(phoneBlockerCodes, i),
    ];
  }

  /// File names the session may copy (added or updated).
  List<String> get push => [
    for (final m in [...add, ...update]) m.filename,
  ];

  factory ModPlanPreview.fromMap(Map<dynamic, dynamic> m) {
    List<String> texts(String k) => [
      for (final e in (m[k] as List? ?? const [])) '$e',
    ];
    List<PlannedMod> mods(String k) => [
      for (final e in (m[k] as List? ?? const [])) PlannedMod.fromMap(e as Map),
    ];
    return ModPlanPreview(
      hasChanges: m['has_changes'] == true,
      blockingErrors: texts('blocking_errors'),
      warnings: texts('warnings'),
      requiresConfirmation: m['requires_confirmation'] == true,
      add: mods('mods_to_add'),
      update: mods('mods_to_update'),
      keep: mods('mods_to_keep'),
      remove: [
        for (final e in (m['mods_to_remove'] as List? ?? const []))
          '${(e as Map)['filename']}',
      ],
      phoneBlockers: texts('phone_blockers'),
      keptFromComputer: texts('phone_kept'),
      blockingErrorCodes: texts('blocking_error_codes'),
      phoneBlockerCodes: texts('phone_blocker_codes'),
    );
  }

  factory ModPlanPreview.failed(String message, {String code = 'generic'}) =>
      ModPlanPreview(blockingErrors: [message], blockingErrorCodes: [code]);
}

/// What happened to one mod in the last install.
enum ModOutcome {
  installed,
  alreadyThere,
  removed,

  /// Staged from the computer, a mod the phone cannot install: kept.
  keptFromComputer,

  /// Hot reload: the new file is in place, the camera's MENU loads it.
  openMenu,
  notDone,
}

/// Per-mod status after an install, from the receipt's mlv2_sync lists
/// (mods_pushed, mods_reloaded, mods_removed) and the plan's keep list.
Map<String, ModOutcome> modOutcomes(ModInstallResult r, ModPlanPreview plan) {
  final sync = (r.receipt?['mlv2_sync'] as Map?) ?? const {};
  List<String> names(Object? v) => [
    for (final e in (v as List? ?? const []))
      e is Map ? '${e['filename']}' : '$e',
  ];
  final installed = {
    ...names(sync['mods_pushed']),
    ...names(sync['mods_reloaded']),
  };
  final removed = names(sync['mods_removed']).toSet();
  final out = <String, ModOutcome>{};
  for (final m in [...plan.add, ...plan.update]) {
    out[m.filename] = switch (m.filename) {
      final f when r.success && r.reloadPending.contains(f) =>
        ModOutcome.openMenu,
      final f when r.success && installed.contains(f) => ModOutcome.installed,
      _ => ModOutcome.notDone,
    };
  }
  for (final f in plan.keptFromComputer) {
    out[f] = ModOutcome.keptFromComputer;
  }
  for (final m in plan.keep) {
    out[m.filename] = r.success ? ModOutcome.alreadyThere : ModOutcome.notDone;
  }
  for (final f in plan.remove) {
    out[f] = r.success && removed.contains(f)
        ? ModOutcome.removed
        : ModOutcome.notDone;
  }
  return out;
}
