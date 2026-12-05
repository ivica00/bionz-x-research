import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../models/mods_models.dart';
import '../models/phone_mods.dart';
import '../ui/lab_widgets.dart';
import '../ui/mods_labels.dart';
import '../ui/mods_widgets.dart';
import '../ui/tokens.dart';
import 'mods_camera_choice.dart';
import 'mods_tab.dart';
import 'phone_mods_controller.dart';

/// The bar fixed at the bottom of the Mods tab: the screen's one action,
/// named for what it does ("Check the camera" until the camera is checked,
/// then "Install 2 mods on the A6400"), and one line saying why it waits
/// or that nothing is written before the confirmation.
class ModsInstallBar extends StatelessWidget {
  const ModsInstallBar({super.key, required this.controller});

  final ModsController controller;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = controller;
    final phase = ModsPhase.of(c.status);
    final usb = c.status?.usb;
    final count = c.onPhone ? c.phoneMods.orderedSelection.length : 0;
    final check = c.reading || phase == ModsPhase.attached;
    // Nothing the phone can install on this camera (the list says why):
    // no bar, unless a camera waits for its check.
    if (!check && !c.hasInstallable) return const SizedBox.shrink();
    final name = modsCameraName(c.choice.model);
    final plugged = c.plugged;
    final VoidCallback? onPressed;
    final String note;
    if (check) {
      onPressed = c.scanning ? null : c.scan;
      note = c.reading ? l.usbReading : l.modsCheckReadOnly;
    } else if (!c.isPlugged) {
      onPressed = null;
      note = l.modsNoteOffline;
    } else if (usb == null || !usb.done) {
      onPressed = null;
      note = l.phoneModsNeedsScan;
    } else if (plugged != null && !c.matchesPlugged) {
      onPressed = null;
      note = l.modsNoteOtherCamera(modsCameraLabel(l, c, plugged));
    } else {
      final why = _whyNot(l);
      onPressed = why == null && count > 0
          ? () => startPhoneModsInstall(context, controller)
          : null;
      note =
          why ?? (count == 0 ? l.phoneModsNoneSelected : l.phoneModsReadyNote);
    }
    return Material(
      color: LabColors.surface,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: LabColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.gutter,
              Space.sm,
              Space.gutter,
              Space.sm,
            ),
            child: MaxWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    key: ValueKey(check ? 'modsCheckCamera' : 'installMods'),
                    onPressed: onPressed,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: Text(
                      check
                          ? l.modsDetect
                          : l.phoneModsInstallOn(count, name, vowelOf(name)),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  if (c.reading) ...[
                    const SizedBox(height: Space.xs),
                    const LinearProgressIndicator(),
                  ],
                  const SizedBox(height: Space.xxs),
                  Text(
                    note,
                    key: const ValueKey('modsBarNote'),
                    textAlign: TextAlign.center,
                    style: LabType.caption.copyWith(
                      color: c.reading ? LabColors.danger : LabColors.inkSoft,
                      fontWeight: c.reading ? FontWeight.w700 : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Why the checked camera cannot take an install now, or null.
  String? _whyNot(AppLocalizations l) {
    final c = controller;
    final usb = c.status!.usb!;
    final t = c.onPhone ? c.phoneMods.target : null;
    if (usb.detect != null &&
        t != null &&
        t.loaderRelease != null &&
        !usb.identityConfirmed(t.model, t.firmware)) {
      return l.phoneModsIdentityUnconfirmed(
        modsCameraName(t.model),
        t.firmware,
      );
    }
    if (c.canInstallMods) return null;
    if (usb.installBlockers.isEmpty) return l.phoneModsNeedsScan;
    final reason = l.modsErrorText(
      usb.firstBlockerCode,
      _facts(c, const ModPlanPreview()),
    );
    return l.phoneModsBlockedNote(afterColon(reason));
  }
}

/// What a plain refusal or failure may name, for [plan] on [c]'s camera,
/// with the mods' plain [names].
ModsErrorFacts _facts(
  ModsController c,
  ModPlanPreview plan, {
  bool wrote = false,
  _Names? names,
}) {
  final t = c.target;
  final phone = c.phoneMods;
  final selected = phone.orderedSelection.toSet();
  final ticked = [
    for (final m in t?.mods ?? const <CatalogMod>[])
      if (selected.contains(m.id)) m,
  ];
  // Two ticked mods of one exclusive group.
  final groups = <String, List<CatalogMod>>{};
  for (final m in ticked) {
    if (m.exclusiveGroup case final g?) (groups[g] ??= []).add(m);
  }
  final pair = groups.values.where((g) => g.length > 1).firstOrNull;
  String title(CatalogMod m) => names?.l.modTitle(m.id) ?? m.title;
  return ModsErrorFacts(
    wrote: wrote,
    names: [for (final f in plan.remove) names?.ofFile(f) ?? f].join(', '),
    first: pair == null ? '' : title(pair[0]),
    second: pair == null ? '' : title(pair[1]),
    count: selected.length,
    max: t?.maxActiveMods ?? 0,
    model: phone.target?.model ?? t?.model ?? '',
    firmware: phone.target?.firmware ?? t?.firmware ?? '',
  );
}

/// The plain names an install shows: a catalog mod by its plain title, a
/// file of the owner's by its file name.
class _Names {
  _Names(this.l, this.target, [this.phone]);

  final AppLocalizations l;
  final ModsTarget? target;

  /// The phone's files: a file's own warning replaces the catalog's.
  final PhoneModsController? phone;

  CatalogMod? _byFile(String filename) {
    final lower = filename.toLowerCase();
    return target?.mods
        .where((m) => m.filename.toLowerCase() == lower)
        .firstOrNull;
  }

  String ofFile(String filename) {
    final m = _byFile(filename);
    return m == null ? filename : (l.modTitle(m.id) ?? m.title);
  }

  String ofPlanned(PlannedMod m) => m.id.startsWith('custom:')
      ? m.filename
      : (l.modTitle(m.id) ?? ofFile(m.filename));

  /// "Open Gate video, step 1: Only tested in simulation so far. …" for
  /// each mod of [plan] that has a warning, in the app's language.
  List<(String, String)> warnings(ModPlanPreview plan) => [
    for (final p in [...plan.add, ...plan.update, ...plan.keep])
      if (_byFile(p.filename) case final m? when m.warning != null)
        (ofPlanned(p), l.modShortWarning(m, pin: phone?.pin(m.id))!),
  ];
}

/// The install: the preview (plan_install() on the last check), refused
/// with template A when it cannot run; "Before you install" (what
/// changes, what is REMOVED, the three things to know, the battery tick
/// and a separate tick for the warnings); a confirm dialog that repeats
/// the removals and names the warnings read; then a progress view that
/// cannot be dismissed while the camera is written, and each mod's status
/// (templates B and C when it stops).
Future<void> startPhoneModsInstall(
  BuildContext context,
  ModsController controller,
) async {
  final phone = controller.phoneMods;
  final plan = await phone.plan(controller.status);
  if (!context.mounted) return;
  if (plan.blockers.isNotEmpty || !plan.hasChanges) {
    await showDialog<void>(
      context: context,
      builder: (ctx) => _Refusal(controller: controller, plan: plan),
    );
    return;
  }
  final acknowledged = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _BeforeInstall(plan: plan, controller: controller),
  );
  if (acknowledged == null || !context.mounted) return;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => _Confirm(plan: plan, controller: controller),
  );
  if (confirmed != true || !context.mounted) return;
  // The camera may have left while the dialogs were open: then the refusal
  // is the result the progress dialog shows, and nothing is sent.
  final running = phone.install(
    controller.status,
    plan,
    acknowledged: acknowledged,
    ready: controller.canInstallMods,
  );
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _Progress(controller: controller),
  );
  await running;
  // The camera changed: check it again before offering anything else.
  await controller.scan();
}

/// Template A: refused before anything is written. The plain reasons, that
/// nothing was written, the raw texts folded.
class _Refusal extends StatelessWidget {
  const _Refusal({required this.controller, required this.plan});

  final ModsController controller;
  final ModPlanPreview plan;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final codes = plan.blockers.isEmpty ? ['nothing_to_do'] : plan.blockerCodes;
    final facts = _facts(controller, plan, names: _Names(l, controller.target, controller.phoneMods));
    final reasons = {for (final c in codes) l.modsErrorText(c, facts)};
    final detect = controller.status?.usb?.detect;
    String read(String key) {
      final v = detect?[key];
      return v is String && v.isNotEmpty ? v : '—';
    }

    return AlertDialog(
      key: const ValueKey('phoneModsBlocked'),
      title: Text(l.phoneModsBlockedTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final r in reasons)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.xs),
                child: Text(r, style: LabType.body),
              ),
            Text(
              l.installFailedNothing,
              style: LabType.body.copyWith(fontWeight: FontWeight.w700),
            ),
            if (plan.blockers.isNotEmpty)
              ModsFold(
                key: const ValueKey('refusalDetails'),
                title: l.techDetails,
                children: [
                  if (codes.contains('identity'))
                    Text(
                      l.modsErrIdentity(
                        read('model_name'),
                        read('model_code'),
                        read('firmware_version'),
                      ),
                      style: LabType.caption.copyWith(color: LabColors.ink),
                    ),
                  for (final b in plan.blockers)
                    Padding(
                      padding: const EdgeInsets.only(top: Space.xxs),
                      child: SelectableText(
                        b,
                        style: LabType.code.copyWith(fontSize: 11),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.close),
        ),
      ],
    );
  }
}

/// The mods an install removes from the camera, in red, with what is not
/// touched and how to keep them.
class _RemoveList extends StatelessWidget {
  const _RemoveList({required this.names});

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ModsRuleBlock(
      key: const ValueKey('phoneModsRemoveList'),
      color: LabColors.danger,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.phoneModsRemoveTitle(names.length),
            style: LabType.label.copyWith(color: LabColors.danger),
          ),
          for (final n in names)
            Text(
              '· $n',
              style: LabType.caption.copyWith(
                color: LabColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          const SizedBox(height: Space.xxs),
          Text(
            l.phoneModsRemoveSafe,
            style: LabType.caption.copyWith(color: LabColors.ink),
          ),
          Text(l.phoneModsRemoveExplain, style: LabType.caption),
        ],
      ),
    );
  }
}

/// The warnings of the mods an install adds or keeps, in the app's
/// language, the computer's English folded.
class _Warnings extends StatelessWidget {
  const _Warnings({required this.lines, required this.english});

  final List<(String, String)> lines;
  final List<String> english;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final style = LabType.caption.copyWith(color: LabColors.warning);
    return ModsRuleBlock(
      key: const ValueKey('phoneModsWarnings'),
      color: LabColors.warning,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.phoneModsWarnings,
            style: LabType.label.copyWith(color: LabColors.warning),
          ),
          for (final (mod, warning) in lines)
            Padding(
              padding: const EdgeInsets.only(top: Space.xxs),
              child: Text(l.phoneModsWarningLine(mod, warning), style: style),
            ),
          if (lines.isEmpty)
            for (final w in english)
              Text(w, locale: const Locale('en'), style: style),
          if (lines.isNotEmpty && english.isNotEmpty)
            ModsFold(
              title: l.modsCatalogText,
              dense: true,
              children: [
                for (final w in english)
                  Text(w, locale: const Locale('en'), style: LabType.caption),
              ],
            ),
        ],
      ),
    );
  }
}

/// "Before you install": pops true or false (the owner's tick for the
/// warnings), or null to stop.
class _BeforeInstall extends StatefulWidget {
  const _BeforeInstall({required this.plan, required this.controller});

  final ModPlanPreview plan;
  final ModsController controller;

  @override
  State<_BeforeInstall> createState() => _BeforeInstallState();
}

class _BeforeInstallState extends State<_BeforeInstall> {
  bool _battery = false;
  bool _warningsRead = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final p = widget.plan;
    final names = _Names(l, widget.controller.target, widget.controller.phoneMods);
    final needsAck = p.requiresConfirmation;
    final warnings = names.warnings(p);
    Widget list(String title, List<String> items) => Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: LabType.label),
          for (final n in items)
            Text('· $n', style: LabType.body.copyWith(color: LabColors.ink)),
        ],
      ),
    );
    final body = LabType.body.copyWith(color: LabColors.ink);
    final canGo = _battery && (!needsAck || _warningsRead);
    final height = MediaQuery.sizeOf(context).height;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height * 0.9),
      child: SafeArea(
        child: SingleChildScrollView(
          key: const ValueKey('phoneModsPlan'),
          padding: const EdgeInsets.fromLTRB(
            Space.gutter,
            0,
            Space.gutter,
            Space.lg,
          ),
          child: MaxWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.phoneModsPlanTitle,
                  style: LabType.heading.copyWith(fontSize: 22),
                ),
                ModsHeading(l.phoneModsChangesTitle),
                if (p.add.isNotEmpty || p.update.isNotEmpty)
                  list(l.phoneModsCopy, [
                    for (final m in [...p.add, ...p.update]) names.ofPlanned(m),
                  ]),
                if (p.keep.isNotEmpty)
                  list(l.phoneModsKeep, [
                    for (final m in p.keep) names.ofPlanned(m),
                  ]),
                if (p.keptFromComputer.isNotEmpty)
                  list(l.phoneModsKeptTitle, [
                    for (final f in p.keptFromComputer) names.ofFile(f),
                  ]),
                if (p.remove.isNotEmpty) ...[
                  _RemoveList(
                    names: [for (final f in p.remove) names.ofFile(f)],
                  ),
                  const SizedBox(height: Space.xs),
                ],
                Text(
                  l.phoneModsIntro,
                  style: LabType.caption.copyWith(color: LabColors.inkSoft),
                ),
                ModsHeading(l.phoneModsKnowTitle),
                for (final b in [
                  l.phoneModsWhat,
                  l.installWhere,
                  l.phoneModsUndo,
                  l.phoneModsCheckedShort,
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.xs),
                    child: Text(b, style: body),
                  ),
                ModsFold(
                  key: const ValueKey('phoneModsCheckedFold'),
                  title: l.phoneModsCheckedTitle,
                  dense: true,
                  children: [Text(l.phoneModsChecked, style: LabType.caption)],
                ),
                ModsFold(
                  key: const ValueKey('phoneModsTechFold'),
                  title: l.techDetails,
                  dense: true,
                  children: [
                    Text(l.installWhereTech, style: LabType.caption),
                    for (final f in [...p.push, ...p.remove])
                      Text(f, style: LabType.code.copyWith(fontSize: 11.5)),
                  ],
                ),
                if (warnings.isNotEmpty || p.warnings.isNotEmpty) ...[
                  const SizedBox(height: Space.sm),
                  _Warnings(lines: warnings, english: p.warnings),
                ],
                const SizedBox(height: Space.sm),
                Text(
                  l.installRules,
                  style: body.copyWith(fontWeight: FontWeight.w700),
                ),
                CheckboxListTile(
                  key: const ValueKey('phoneModsBattery'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _battery,
                  onChanged: (v) => setState(() => _battery = v ?? false),
                  title: Text(l.installBatteryOk, style: LabType.label),
                ),
                if (needsAck)
                  CheckboxListTile(
                    key: const ValueKey('phoneModsAcknowledge'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _warningsRead,
                    onChanged: (v) =>
                        setState(() => _warningsRead = v ?? false),
                    title: Text(l.phoneModsAcknowledge, style: LabType.label),
                  ),
                const SizedBox(height: Space.sm),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l.cancel),
                    ),
                    const Spacer(),
                    FilledButton(
                      key: const ValueKey('phoneModsContinue'),
                      onPressed: canGo
                          ? () => Navigator.of(context).pop(_warningsRead)
                          : null,
                      child: Text(l.installContinue),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Write to the camera now?": what goes where, the removals again in red,
/// the warnings read by their titles.
class _Confirm extends StatelessWidget {
  const _Confirm({required this.plan, required this.controller});

  final ModPlanPreview plan;
  final ModsController controller;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final names = _Names(l, controller.target, controller.phoneMods);
    final warned = [for (final (mod, _) in names.warnings(plan)) mod];
    return AlertDialog(
      title: Text(l.installConfirmTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.phoneModsConfirmBody(plan.push.length, plan.remove.length),
              style: LabType.body,
            ),
            if (plan.remove.isNotEmpty) ...[
              const SizedBox(height: Space.sm),
              _RemoveList(
                names: [for (final f in plan.remove) names.ofFile(f)],
              ),
            ],
            if (warned.isNotEmpty || plan.warnings.isNotEmpty) ...[
              const SizedBox(height: Space.sm),
              Text(
                l.phoneModsConfirmWarnings(
                  warned.isEmpty ? plan.warnings.join('; ') : warned.join(', '),
                ),
                key: const ValueKey('phoneModsWarnings'),
                style: LabType.caption.copyWith(
                  color: LabColors.warning,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const ValueKey('phoneModsConfirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l.modsInstall),
        ),
      ],
    );
  }
}

/// The install as it runs (cannot be dismissed), then its result: done,
/// or stopped with template B (nothing written) or C (written in working
/// memory: a restart erases it).
class _Progress extends StatelessWidget {
  const _Progress({required this.controller});

  final ModsController controller;

  PhoneModsController get phone => controller.phoneMods;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: phone,
      builder: (ctx, _) {
        final l = ctx.l10n;
        final result = phone.result;
        final busy = phone.installing || result == null;
        return PopScope(
          canPop: !busy,
          child: AlertDialog(
            title: Text(
              busy
                  ? l.phoneModsProgressTitle
                  : (result.success
                        ? l.installDoneTitle
                        : l.installFailedTitle),
            ),
            content: SingleChildScrollView(
              child: busy ? _running(ctx) : _result(ctx, result),
            ),
            actions: [
              if (!busy)
                FilledButton(
                  key: const ValueKey('phoneModsClose'),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(l.close),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _running(BuildContext context) {
    final l = context.l10n;
    final p = phone.progress ?? const ModInstallProgress(step: 'scan');
    final upload = p.total > 0;
    final names = _Names(l, controller.target, controller.phoneMods);
    String uploading() {
      final file = (p.path ?? '').split('/').last;
      final bare = file.replaceAll(RegExp(r'^\.|\.part$|\.tmp$'), '');
      final name = (p.path ?? '').contains('/mlv2/')
          ? l.modsLoaderName
          : names.ofFile(bare);
      return l.installUploaded(name, (100 * p.done / p.total).round());
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.installStep(p.step), style: LabType.label),
        if (upload)
          Text(
            uploading(),
            key: const ValueKey('installUploaded'),
            style: LabType.caption.copyWith(color: LabColors.ink),
          ),
        const SizedBox(height: Space.sm),
        LinearProgressIndicator(value: upload ? p.done / p.total : null),
        const SizedBox(height: Space.sm),
        Text(
          l.installDoNotUnplug,
          style: LabType.caption.copyWith(
            color: LabColors.danger,
            fontWeight: FontWeight.w700,
          ),
        ),
        ModsFold(
          key: const ValueKey('installProgressDetails'),
          title: l.techDetails,
          dense: true,
          children: [
            // The Mac's own step message, as its Guided Setup shows it.
            if (p.message.isNotEmpty)
              Text(
                p.message,
                locale: const Locale('en'),
                style: LabType.caption,
              ),
            if (upload)
              Text(
                '${p.path ?? ''} ${p.done}/${p.total}',
                style: LabType.code.copyWith(fontSize: 11),
              ),
          ],
        ),
      ],
    );
  }

  Widget _result(BuildContext context, ModInstallResult r) {
    final l = context.l10n;
    final log = [...r.logs, if (r.logs.isNotEmpty) '', ...r.log].join('\n');
    final plan = phone.installedPlan ?? const ModPlanPreview();
    final outcomes = modOutcomes(r, plan);
    final names = _Names(l, controller.target, controller.phoneMods);
    final warnings = r.success
        ? names.warnings(plan)
        : const <(String, String)>[];
    final stepId = RegExp(r'^\[([a-z0-9_]+)\]').firstMatch(r.step ?? '')?[1];
    final logFold = ModsFold(
      key: const ValueKey('installLog'),
      title: l.modsRawLog,
      dense: true,
      children: [
        SelectableText(log, style: LabType.code.copyWith(fontSize: 10)),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: log)),
            child: Text(l.modsCopyLog),
          ),
        ),
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (r.success)
          Text(l.phoneModsDoneBody, style: LabType.body)
        else ...[
          Text(
            l.modsErrorText(
              r.code,
              _facts(controller, plan, wrote: r.wrote, names: names),
            ),
            key: const ValueKey('installFailureReason'),
            style: LabType.body,
          ),
          const SizedBox(height: Space.xs),
          Text(
            r.wrote ? l.installFailedRam : l.installFailedNothing,
            key: const ValueKey('installFailureWritten'),
            style: LabType.body.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
        const SizedBox(height: Space.sm),
        for (final e in outcomes.entries)
          Padding(
            key: ValueKey('outcome-${e.key}'),
            padding: const EdgeInsets.only(bottom: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    names.ofFile(e.key),
                    style: LabType.caption.copyWith(color: LabColors.ink),
                  ),
                ),
                const SizedBox(width: Space.xs),
                Flexible(
                  child: Text(
                    l.phoneModsOutcome(e.value.name),
                    textAlign: TextAlign.end,
                    style: LabType.caption.copyWith(
                      color: e.value == ModOutcome.notDone
                          ? LabColors.warning
                          : LabColors.live,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        for (final name in r.reloadPending) ...[
          const SizedBox(height: Space.xs),
          Text(
            l.phoneModsReloadPending(names.ofFile(name)),
            style: LabType.caption.copyWith(color: LabColors.warning),
          ),
        ],
        for (final (mod, warning) in warnings) ...[
          const SizedBox(height: Space.xs),
          Text(
            l.phoneModsWarningLine(mod, warning),
            style: LabType.caption.copyWith(color: LabColors.warning),
          ),
        ],
        if (r.receiptPath != null) ...[
          const SizedBox(height: Space.xs),
          Text(l.installReceiptSaved, style: LabType.caption),
        ],
        if (r.success)
          logFold
        else
          ModsFold(
            key: const ValueKey('installFailureDetails'),
            title: l.techDetails,
            children: [
              if (r.step != null)
                Text(
                  l.installStoppedAt(
                    stepId == null
                        ? r.step!
                        : '${l.installStep(stepId)} (${r.step})',
                  ),
                  style: LabType.caption,
                ),
              SelectableText(
                r.message,
                style: LabType.code.copyWith(fontSize: 11),
              ),
              logFold,
            ],
          ),
      ],
    );
  }
}
