import 'dart:developer' as developer;
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/mods_models.dart';
import '../models/mods_trials.dart';
import '../models/phone_mods.dart';
import '../ui/lab_icons.dart';
import '../ui/lab_widgets.dart';
import '../ui/mods_labels.dart';
import '../ui/mods_widgets.dart';
import '../ui/photo_widgets.dart';
import '../ui/tokens.dart';
import 'mods_camera_choice.dart';
import 'mods_tab.dart';
import 'phone_mods_controller.dart';

/// The mods of the camera on screen: the ones ready for it, ticked or not,
/// each with what it does and how it was tried on this body and build;
/// then the ones not yet, each with its reason in plain words; the
/// developer tests folded; and the owner's own .mod file. A body without a
/// catalog says so instead.
class ModsMods extends StatelessWidget {
  const ModsMods({super.key, required this.controller});

  final ModsController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final catalog = c.catalog;
    if (catalog == null) return const SizedBox(height: Space.xxl);
    final t = c.target;
    if (t == null) return _NoMods(controller: c);
    final l = context.l10n;
    final name = modsCameraName(c.choice.model);
    final rows = [
      for (final m in t.mods) (mod: m, where: modWhere(c.phoneMods, t, m.id)),
    ];
    bool dev(CatalogMod m) => devTestModIds.contains(m.id);
    final ready = [
      for (final r in rows)
        if (!dev(r.mod) && r.where.kind == WhereKind.phone) r,
    ];
    final notYet = [
      for (final r in rows)
        if (!dev(r.mod) && r.where.kind != WhereKind.phone)
          (mod: r.mod, why: modsWhyNot(l, c, r.mod.id, r.where)!),
    ];
    final devRows = [
      for (final r in rows)
        if (dev(r.mod)) r,
    ];
    // One reason for all (no mod loader for this body yet): said once.
    final reasons = {for (final r in notYet) r.why};
    final shared = notYet.length > 1 && reasons.length == 1
        ? reasons.first
        : null;
    Widget readyRow(({CatalogMod mod, ModWhere where}) r) => _ReadyRow(
      key: ValueKey('mod-${r.mod.id}'),
      controller: c,
      mod: r.mod,
      where: r.where,
    );
    Widget notYetRow(CatalogMod m, String? why) => _NotYetRow(
      key: ValueKey('mod-${m.id}'),
      controller: c,
      mod: m,
      why: why,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ready.isNotEmpty) ...[
          _SectionTitle(
            l.modsAvailableTitle(name),
            key: const ValueKey('modsAvailable'),
            note: l.modsAvailableNote,
          ),
          RowGroup(children: [for (final r in ready) readyRow(r)]),
        ],
        if (notYet.isNotEmpty) ...[
          _SectionTitle(
            l.modsNotYetTitle(name),
            key: const ValueKey('modsNotYet'),
            note: shared,
          ),
          RowGroup(
            children: [
              for (final r in notYet)
                notYetRow(r.mod, shared == null ? r.why : null),
            ],
          ),
        ],
        if (devRows.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Space.sm),
            child: ColoredBox(
              color: LabColors.surface,
              child: Padding(
                padding: const EdgeInsets.only(left: Space.md, right: Space.xs),
                child: ModsFold(
                  key: const ValueKey('modsDevTests'),
                  title: l.modsDevGroup,
                  children: [
                    for (final r in devRows)
                      r.where.kind == WhereKind.phone
                          ? readyRow(r)
                          : notYetRow(
                              r.mod,
                              modsWhyNot(l, c, r.mod.id, r.where),
                            ),
                  ],
                ),
              ),
            ),
          ),
        if (c.onPhone && c.phoneMods.loaderPublished)
          ModsOwnFile(controller: c),
      ],
    );
  }
}

/// A section's title, and a short line under it.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {super.key, this.note});

  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.xxs, Space.lg, 0, Space.xs),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: LabType.heading.copyWith(fontSize: 18)),
        ),
        if (note case final n?) ...[
          const SizedBox(height: 2),
          Text(n, style: LabType.body),
        ],
      ],
    ),
  );
}

/// A body without a catalog: no mods for it yet, and the bodies that have
/// some.
class _NoMods extends StatelessWidget {
  const _NoMods({required this.controller});

  final ModsController controller;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final model = controller.choice.model;
    final known = controller.catalog?.targets ?? const <ModsTarget>[];
    return Padding(
      key: const ValueKey('modsNone'),
      padding: const EdgeInsets.only(top: Space.lg),
      child: Container(
        color: LabColors.surface,
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                model.isEmpty
                    ? l.modsNoneForCamera
                    : l.modsNoneForModel(modsCameraName(model)),
                style: LabType.heading.copyWith(fontSize: 18),
              ),
            ),
            if (known.isNotEmpty) ...[
              const SizedBox(height: Space.xxs),
              Text(
                l.modsNoneBody(
                  [for (final t in known) modsCameraName(t.model)].join(', '),
                ),
                style: LabType.body,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

enum WhereKind {
  /// Ticked here and installed from the phone.
  phone,

  /// No file is published for this camera build.
  noFile,

  /// A file is published, but it keeps a setting in the camera after it is
  /// switched off: the phone leaves it to the computer.
  computerOnly,

  /// Published, but this copy of the app was built without the file.
  notInBuild,

  /// The camera's build was read but is not one the phone has files for.
  unknownBuild,

  /// No Mod Loader v2 is published for this body (the ILCE-6400A).
  noLoader,

  /// No phone manifest for this body.
  unknown,
}

/// Where a catalog mod installs from, with the phone's file for it.
class ModWhere {
  const ModWhere(this.kind, {this.pin, this.builds});

  final WhereKind kind;

  /// The phone's file for this mod, when it has one.
  final PhoneModPin? pin;

  /// Before the camera's build is known: the builds that have a file.
  final List<String>? builds;
}

/// The (target, build, mod) whose missing file was logged already.
final Set<String> _missingLogged = {};

/// Where [id] installs from, for the camera's target and build.
ModWhere modWhere(PhoneModsController phone, ModsTarget t, String id) {
  final target = phone.target;
  if (target == null || phone.manifest?.forModel(t.model) == null) {
    return const ModWhere(WhereKind.unknown);
  }
  final pin = phone.pin(id);
  if (pin == null) return const ModWhere(WhereKind.unknown);
  // No mod loader for this body: nothing installs from the phone yet.
  if (!phone.loaderPublished) return ModWhere(WhereKind.noLoader, pin: pin);
  if (pin.computerOnly) return ModWhere(WhereKind.computerOnly, pin: pin);
  if (!pin.available) {
    final unknownBuild = phone.buildRead && phone.build == null;
    return ModWhere(
      unknownBuild ? WhereKind.unknownBuild : WhereKind.noFile,
      pin: pin,
    );
  }
  if (!phone.installable(id)) {
    // Pinned and published, yet not in this APK: a build problem.
    final key = '${target.targetId}/${phone.build}/$id';
    if (_missingLogged.add(key)) {
      developer.log(
        'Mod file missing from this app build: $key '
        '(${phone.unavailableReason(id)})',
        name: 'bionz.mods',
      );
    }
    return ModWhere(WhereKind.notInBuild, pin: pin);
  }
  return ModWhere(
    WhereKind.phone,
    pin: pin,
    // Before the build is known: the builds that have this file.
    builds: target.buildProbe && !phone.buildRead
        ? target.entry(id)?.builds
        : null,
  );
}

/// Why [id] is not ready for the camera on screen, in plain words; null
/// when it is.
String? modsWhyNot(
  AppLocalizations l,
  ModsController c,
  String id,
  ModWhere w,
) {
  final name = modsCameraName(c.choice.model);
  final phone = c.phoneMods;
  final builds = phone.target?.entry(id)?.builds ?? const <String>[];
  switch (w.kind) {
    case WhereKind.phone:
      return null;
    case WhereKind.computerOnly:
      return l.modsWhyKeepsSetting;
    case WhereKind.noLoader:
      return l.phoneModsNoLoader(name);
    case WhereKind.unknownBuild:
      return builds.isEmpty
          ? l.modsWhyNotOnPhone(name)
          : l.modsWhyUnknownBuild(builds.join(', '));
    case WhereKind.notInBuild:
      return l.modsWhyMissingFile;
    case WhereKind.unknown:
      return l.modsWhyNotOnPhone(name);
    case WhereKind.noFile:
      final build = phone.build;
      if (builds.isNotEmpty && build != null && build.isNotEmpty) {
        return l.modsWhyOtherBuild(builds.join(', '), build);
      }
      for (final other in phone.manifest?.targets ?? const []) {
        if (other.model == c.choice.model) continue;
        if (other.entry(id)?.builds.isNotEmpty ?? false) {
          final o = modsCameraName(other.model);
          return l.modsWhyOtherBody(o, vowelOf(o), name, vowelOf(name));
        }
      }
      // No file on any build: phone_mods.json says why (a file can exist on
      // the computer, as FilmSimulations.mod does), so not "not made".
      return l.modsWhyNotOnPhone(name);
  }
}

/// How [mod] was tried on the camera on screen: for its build, or before
/// the build is known, what every build with a file agrees on.
ModTrial? modsTrial(ModsController c, CatalogMod mod, ModWhere w) {
  final t = c.phoneMods.target;
  if (t == null) return null;
  final build = c.phoneMods.build;
  if (build != null) {
    return modTrialFor(t.targetId, build, mod, pin: w.pin);
  }
  final trials = {
    for (final b in t.entry(mod.id)?.builds ?? const <String>[])
      modTrialFor(t.targetId, b, mod, pin: t.pin(mod.id, b)),
  };
  return trials.length == 1 ? trials.first : null;
}

/// A line under a ready mod saying it is made for some versions only,
/// while the camera's is not known; null otherwise.
String? _onlyBuilds(AppLocalizations l, ModsController c, ModWhere w) {
  final builds = w.builds;
  final all = c.phoneMods.target?.builds ?? const <String>[];
  if (builds == null || builds.length >= all.length) return null;
  return l.modsOnlyBuilds(builds.join(', '));
}

/// A mod the phone can install here: its tick (the whole row ticks it),
/// its plain title, what it does in one line, how it was tried on this
/// body and build; the arrow opens its sheet.
class _ReadyRow extends StatelessWidget {
  const _ReadyRow({
    super.key,
    required this.controller,
    required this.mod,
    required this.where,
  });

  final ModsController controller;
  final CatalogMod mod;
  final ModWhere where;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final phone = controller.phoneMods;
    final title = l.modTitle(mod.id) ?? mod.title;
    final on = phone.selected.contains(mod.id);
    final trial = modsTrial(controller, mod, where);
    final tried = l.modTrialLine(
      trial,
      modsCameraName(controller.choice.model),
    );
    final only = _onlyBuilds(l, controller, where);
    return InkWell(
      onTap: () => phone.toggle(mod.id, !on),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.xxs, Space.xs, 0, Space.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              key: ValueKey('phoneMod-${mod.id}'),
              value: on,
              onChanged: (v) => phone.toggle(mod.id, v ?? false),
              semanticLabel: title,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: Space.sm - 1),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(title, style: LabType.heading),
                    const SizedBox(height: 2),
                    Text(
                      l.modPlain(mod.id) ?? mod.summaryIn(l.localeName),
                      style: LabType.body,
                    ),
                    if (tried != null) ...[
                      const SizedBox(height: Space.xxs),
                      Text(
                        tried,
                        key: ValueKey('modTried-${mod.id}'),
                        style: LabType.caption.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: trial == ModTrial.camera
                              ? LabColors.live
                              : LabColors.warning,
                        ),
                      ),
                    ],
                    if (only != null) ...[
                      const SizedBox(height: Space.xxs),
                      Text(only, style: LabType.caption),
                    ],
                  ],
                ),
              ),
            ),
            IconButton(
              key: ValueKey('modInfo-${mod.id}'),
              tooltip: l.modsMoreDetails,
              onPressed: () => showModSheet(context, controller, mod),
              icon: const ModsChevron(),
            ),
          ],
        ),
      ),
    );
  }
}

/// A mod not ready for the camera on screen: its plain title and why, in
/// one line (none when the section says it for all). Tap for its sheet.
class _NotYetRow extends StatelessWidget {
  const _NotYetRow({
    super.key,
    required this.controller,
    required this.mod,
    this.why,
  });

  final ModsController controller;
  final CatalogMod mod;
  final String? why;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => showModSheet(context, controller, mod),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.md,
            Space.sm,
            Space.sm,
            Space.sm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l.modTitle(mod.id) ?? mod.title,
                      style: LabType.heading.copyWith(color: LabColors.inkSoft),
                    ),
                    if (why case final w?) ...[
                      const SizedBox(height: 2),
                      Text(
                        w,
                        key: ValueKey('modWhy-${mod.id}'),
                        style: LabType.body,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: Space.xs),
              const Padding(
                padding: EdgeInsets.only(top: 3),
                child: ModsChevron(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How well [m] is tested, in plain words: how it was tried on this body
/// and build when that is known (with "Experimental" when the catalog says
/// so), else the catalog's own level.
List<String> modsTestSummary(
  AppLocalizations l,
  ModsController c,
  CatalogMod m,
  ModWhere w,
  ModManagerUi ui,
) {
  final trial = modsTrial(c, m, w);
  final line = l.modTrialLine(trial, modsCameraName(c.choice.model));
  if (line == null) return l.modTestLevels(m, ui, pin: w.pin);
  return [
    if (m.status == ModStatus.experimental) l.modsStatusExperimental,
    line,
  ];
}

/// A mod's sheet: what it does, what to know, how well it is tested, why
/// it is not ready here when it is not, and how it goes away; the Mod
/// Manager's exact texts folded; a button to tick it.
Future<void> showModSheet(
  BuildContext context,
  ModsController controller,
  CatalogMod mod,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (ctx) => ListenableBuilder(
    listenable: controller,
    builder: (ctx, _) => _ModSheet(controller: controller, mod: mod),
  ),
);

class _ModSheet extends StatelessWidget {
  const _ModSheet({required this.controller, required this.mod});

  final ModsController controller;
  final CatalogMod mod;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final lang = l.localeName;
    final target = controller.target;
    if (target == null) return const SizedBox.shrink();
    final ui = controller.catalog?.ui ?? const ModManagerUi();
    final where = modWhere(controller.phoneMods, target, mod.id);
    final phone = controller.phoneMods;
    final installable = where.kind == WhereKind.phone && controller.onPhone;
    final ticked = phone.selected.contains(mod.id);
    final plainTitle = l.modTitle(mod.id);
    final why = modsWhyNot(l, controller, mod.id, where);
    final only = _onlyBuilds(l, controller, where);
    final warning = l.modWarningFor(mod.id, where.pin);
    final know = <String>[
      ?warning,
      ?l.modKnow(mod.id),
      if (warning == null && l.modKnow(mod.id) == null)
        ?mod.warningIn(lang),
      if (mod.requiresAck) l.modsAsksFirst,
    ];
    final body = LabType.body.copyWith(color: LabColors.ink);
    return _SheetFrame(
      key: ValueKey('modSheet-${mod.id}'),
      children: [
        Text(
          plainTitle ?? mod.title,
          style: LabType.heading.copyWith(fontSize: 22),
        ),
        if (plainTitle != null)
          Text(
            mod.title,
            locale: const Locale('en'),
            style: LabType.caption.copyWith(color: LabColors.muted),
          ),
        if (why != null) ...[
          ModsHeading(l.modsNotYetTitle(modsCameraName(target.model))),
          Text(why, style: body.copyWith(color: LabColors.warning)),
        ],
        ModsHeading(l.modsDetailWhat),
        Text(l.modPlain(mod.id) ?? mod.summaryIn(lang), style: body),
        if (know.isNotEmpty) ...[
          ModsHeading(l.modsDetailKnow),
          for (final k in know)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.xxs),
              child: Text(
                k,
                style: body.copyWith(
                  color: k == l.modsAsksFirst
                      ? LabColors.inkSoft
                      : LabColors.warning,
                ),
              ),
            ),
        ],
        ModsHeading(l.modsDetailTested),
        Text(
          modsTestSummary(l, controller, mod, where, ui).join(' · '),
          style: body.copyWith(fontWeight: FontWeight.w700),
        ),
        if (only != null) Text(only, style: LabType.caption),
        if (mod.persistence == ModPersistence.ramOnly) ...[
          const SizedBox(height: Space.sm),
          Text(
            l.modsDetailPowerOff,
            style: LabType.caption.copyWith(color: LabColors.inkSoft),
          ),
          if (installable)
            Text(
              l.modsDetailRemove,
              style: LabType.caption.copyWith(color: LabColors.inkSoft),
            ),
        ],
        const SizedBox(height: Space.xs),
        ModsFold(
          key: const ValueKey('modMacFold'),
          title: l.modsCatalogText,
          children: [
            Text(l.modsMacWords, style: LabType.caption),
            Text(
              l.modsOnComputer(
                '${ui.label('runtime_section')} (${ui.label('runtime_pill')})',
              ),
              style: LabType.caption,
            ),
            _MacText(l.modsMacTitle, mod.title),
            _MacText(l.modsMacSummary, mod.summaryIn(lang)),
            _MacText(l.modsMoreDetails, mod.detailsIn(lang)),
            if (mod.warningIn(lang) case final w?)
              _MacText(l.modsMacWarning, w),
            _MacText(l.modsWorksWith, mod.targetNoteIn(lang)),
            _MacText(l.modsMacStatus, ui.status(mod.statusKey, lang)),
            _MacText(l.modsPersistence, ui.persistenceRamIn(lang)),
            _MacText(l.modsFile, mod.filename, mono: true),
            if (where.kind == WhereKind.noFile &&
                mod.unavailableReasonIn(lang) != null)
              _MacText(l.modsMacSays, mod.unavailableReasonIn(lang)!),
            const SizedBox(height: Space.xxs),
            Text(
              l.modsForTarget(
                modsCameraName(target.model),
                target.firmware,
                target.maxActiveMods,
              ),
              style: LabType.caption,
            ),
            if (mod.exclusiveGroup case final g?)
              Text(
                l.modsExclusive(exclusiveGroupName(g)),
                style: LabType.caption,
              ),
            if (lang != 'en' && mod.translatedTo(lang))
              ModsFold(
                key: const ValueKey('modEnglishFold'),
                title: l.modsInEnglish,
                dense: true,
                children: [
                  for (final text in [
                    mod.summary,
                    mod.details,
                    ?mod.warning,
                    mod.targetNote,
                    if (where.kind == WhereKind.noFile) ?mod.unavailableReason,
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.xxs),
                      child: Text(
                        text,
                        locale: const Locale('en'),
                        style: LabType.caption,
                      ),
                    ),
                ],
              ),
          ],
        ),
        if (installable) ...[
          const SizedBox(height: Space.sm),
          OutlinedButton(
            key: const ValueKey('modSheetTick'),
            onPressed: () {
              phone.toggle(mod.id, !ticked);
              Navigator.of(context).pop();
            },
            child: Text(ticked ? l.modsDetailUntick : l.modsDetailTick),
          ),
        ],
      ],
    );
  }
}

/// A label over its text: the Mod Manager's own words in a fold.
class _MacText extends StatelessWidget {
  const _MacText(this.label, this.text, {this.mono = false});

  final String label;
  final String text;
  final bool mono;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.xs),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: LabType.caption.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          text,
          style: mono
              ? LabType.code.copyWith(fontSize: 11.5)
              : LabType.caption.copyWith(color: LabColors.inkSoft),
        ),
      ],
    ),
  );
}

/// A sheet's scrolling body, inside the screen's width and safe area.
class _SheetFrame extends StatelessWidget {
  const _SheetFrame({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: math.max(320, height * 0.88)),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Space.gutter,
            0,
            Space.gutter,
            Space.lg,
          ),
          child: MaxWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

/// "Add my own .mod file": for a mod someone sent, or built at home. The
/// camera it must be made for (a file cannot say it), the button that
/// picks one (Android's file picker, then the Mac's "+ Add Custom .mod"
/// checks), why a file was refused, and the files added, each ticked or
/// not for the next install.
class ModsOwnFile extends StatelessWidget {
  const ModsOwnFile({super.key, required this.controller});

  final ModsController controller;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final phone = controller.phoneMods;
    final busy = phone.importing;
    final error = phone.importError;
    return Padding(
      key: const ValueKey('ownMods'),
      padding: const EdgeInsets.only(top: Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(
              Space.md,
              Space.xs,
              Space.xs,
              Space.xs,
            ),
            decoration: BoxDecoration(
              border: Border.all(color: LabColors.tick),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.modsOwnTitle, style: LabType.label),
                      const SizedBox(height: 2),
                      Text(
                        l.modsOwnFor(
                          modsCameraLabel(l, controller, controller.choice),
                        ),
                        style: LabType.caption,
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('addCustomMod'),
                  onPressed: busy ? null : phone.importCustom,
                  style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                  icon: LabIcon(
                    LabGlyph.filePlus,
                    size: 18,
                    color: busy ? LabColors.muted : LabColors.ink,
                  ),
                  label: Text(l.modsOwnChoose),
                ),
              ],
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: Space.xs),
            Text(
              l.phoneModsRefused(l.modsImportRefusal(phone.importErrorCode)),
              key: const ValueKey('customRefused'),
              style: LabType.caption.copyWith(color: LabColors.danger),
            ),
            ModsFold(
              key: const ValueKey('customRefusedDetails'),
              title: l.techDetails,
              dense: true,
              children: [
                SelectableText(
                  error,
                  style: LabType.code.copyWith(fontSize: 11),
                ),
              ],
            ),
          ] else if (phone.importedName != null) ...[
            const SizedBox(height: Space.xs),
            Text(
              l.phoneModsAdded(phone.importedName!),
              style: LabType.caption.copyWith(color: LabColors.live),
            ),
          ],
          if (phone.state.custom.isNotEmpty) ...[
            const SizedBox(height: Space.xs),
            RowGroup(
              children: [
                for (final c in phone.state.custom)
                  _CustomChoice(entry: c, phone: phone),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One of the owner's own .mod files: its tick, name, size, what sets it
/// apart (not from the official release, switches on by itself, old
/// format), and a button to remove it.
class _CustomChoice extends StatelessWidget {
  const _CustomChoice({required this.entry, required this.phone});

  final CustomModEntry entry;
  final PhoneModsController phone;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final size = LabFormat.bytes(context, math.max(entry.fileSize, 1024));
    return Padding(
      padding: const EdgeInsets.only(left: Space.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            key: ValueKey('phoneMod-${entry.id}'),
            value: phone.selected.contains(entry.id),
            onChanged: (v) => phone.toggle(entry.id, v ?? false),
            semanticLabel: entry.filename,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.filename,
                    style: LabType.code.copyWith(
                      fontSize: 13,
                      color: LabColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(l.phoneModsCustomSummary(size), style: LabType.caption),
                  const SizedBox(height: Space.xxs),
                  Wrap(
                    spacing: Space.xxs,
                    runSpacing: Space.xxs,
                    children: [
                      LabBadge(
                        l.phoneModsNotOfficial,
                        background: LabColors.surface,
                        color: LabColors.warning,
                        outlined: true,
                      ),
                      if (entry.autoOn)
                        LabBadge(
                          l.phoneModsAutoOn,
                          background: LabColors.warning,
                          color: LabColors.surface,
                        ),
                      if (entry.version == 1)
                        LabBadge(
                          l.phoneModsOldFormat,
                          background: LabColors.warning,
                          color: LabColors.surface,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            key: ValueKey('removeCustom-${entry.id}'),
            tooltip: l.phoneModsRemoveCustom(entry.filename),
            onPressed: () => phone.removeCustom(entry.id),
            icon: const LabIcon(
              LabGlyph.close,
              size: 18,
              color: LabColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
