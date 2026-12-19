import 'package:flutter/material.dart';

import 'package:couple_planner/core/widgets/storage_image.dart';
import 'package:couple_planner/features/money/money_context.dart';
import 'package:couple_planner/features/money/models/money_category.dart';
import 'package:couple_planner/features/money/models/money_entry.dart';
import 'package:couple_planner/features/money/models/split_mode.dart';
import 'package:couple_planner/features/money/pages/add_expense_page.dart';
import 'package:couple_planner/features/money/widgets/money_ui.dart';
import 'package:couple_planner/core/widgets/readable_width.dart';
import 'package:couple_planner/core/language.dart';

/// One expense or recorded payment in full.
///
/// Deliberately the same shape as the editor: a hero carrying the two things
/// that identify the entry, titled cards for everything else, and a pinned
/// action bar. Opening an expense and editing it should feel like the same
/// screen in two states, not two different screens.
class EntryDetailPage extends StatelessWidget {
  const EntryDetailPage({super.key, required this.ctx, required this.entry});

  final MoneyContext ctx;
  final MoneyEntry entry;

  bool get _canEdit =>
      ctx.isAdmin || ctx.membersCanEditExpenses || entry.createdBy == ctx.myUid;

  bool get _isSettlement => entry.type == MoneyEntryType.settlement;

  // ── actions ───────────────────────────────────────────────────────────────

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_isSettlement ? l10n.moneyDeletePaymentQuestion : l10n.moneyDeleteExpenseQuestion),
        content: Text(l10n.moneyDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ctx.repo.deleteEntry(entry);
      if (context.mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.moneyDeleteFailed)),
      );
    }
  }

  void _edit(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => AddExpensePage(ctx: ctx, entry: entry)),
    );
  }

  // ── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final note = entry.note ?? '';
    final image = entry.imagePath;

    return Scaffold(
      appBar: AppBar(title: Text(_isSettlement ? l10n.moneyPayment : l10n.moneyExpense)),
      body: ReadableWidth(child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                _hero(context),
                if (!entry.isValid) _invalidCard(context),
                MoneySection(l10n.moneyHeaderPaidBy, children: [
                  for (final e in _sorted(entry.paidBy))
                    _personRow(context, e.key, e.value),
                ]),
                MoneySection(
                  _isSettlement ? l10n.moneyHeaderReceivedBy : l10n.moneyHeaderSplitBetween,
                  children: [
                    for (final e in _sorted(entry.owes))
                      _personRow(context, e.key, e.value,
                          hint: _isSettlement ? null : _shareHint(e.key)),
                    if (!_isSettlement)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          l10n.moneySplitModeLine(l10n.localeName == 'en'
                              ? entry.splitMode.label.toLowerCase()
                              : entry.splitMode.label),
                          style: TextStyle(
                              fontSize: 12.5,
                              color: Theme.of(context).colorScheme.outline),
                        ),
                      ),
                  ],
                ),
                if (note.isNotEmpty) MoneySection(l10n.moneyHeaderNote, children: [Text(note)]),
                if (image != null)
                  MoneySection(l10n.moneyHeaderPhoto, children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: double.infinity,
                        child: StorageImage(
                          storagePath: image,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ]),
                if (entry.edits.isNotEmpty) _history(context),
                _meta(context),
              ],
            ),
          ),
          if (_canEdit) _actionBar(context),
        ],
      )),
    );
  }

  /// The same hero as the editor, minus the text fields: the description and
  /// the amount, then the qualifiers as quiet chips.
  Widget _hero(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final category = moneyCategory(entry.category);

    final title = _isSettlement
        ? _settlementTitle()
        : (entry.description.isEmpty ? l10n.moneyExpense : entry.description);

    return MoneyHero(
      children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: moneyHeroTitleStyle(context),
            ),
            const SizedBox(height: 16),
            Text(
              ctx.format.format(entry.amount),
              textAlign: TextAlign.center,
              style: moneyHeroAmountStyle(context),
            ),
            // The question anybody actually opens an expense to answer.
            if (ctx.involvesMe(entry)) ...[
              const SizedBox(height: 8),
              Text(
                _myLine(),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: scheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.event_outlined, size: 18),
                  label: Text(moneyDateLabel(entry.date)),
                ),
                if (category != null)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(category.icon, size: 18),
                    label: Text(category.label),
                  ),
              ],
            ),
      ],
    );
  }

  Widget _personRow(BuildContext context, String personId, int amount,
      {String? hint}) {
    final identity = ctx.resolve(personId);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      leading: CircleAvatar(
        radius: 16,
        child: Text(
          moneyInitial(ctx.directory.properNameFor(identity)),
          style: const TextStyle(fontSize: 13),
        ),
      ),
      title: Text(ctx.nameFor(identity)),
      subtitle: (hint == null || hint.isEmpty)
          ? null
          : Text(hint, style: const TextStyle(fontSize: 12.5)),
      trailing: Text(
        ctx.format.format(amount),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _invalidCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      color: scheme.errorContainer,
      child: ListTile(
        leading:
            Icon(Icons.warning_amber_outlined, color: scheme.onErrorContainer),
        title: Text(
          l10n.moneyEntryInvalid,
          style: TextStyle(color: scheme.onErrorContainer, fontSize: 13),
        ),
      ),
    );
  }

  Widget _meta(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final edited = entry.updatedBy;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      child: Text(
        edited == null
            ? l10n.moneyAddedBy(_byName(entry.createdBy))
            : l10n.moneyAddedAndEditedBy(_byName(entry.createdBy), _byName(edited)),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: scheme.outline),
      ),
    );
  }

  /// Every edit, newest first, as a timeline: who and when, then one line per
  /// changed field with the old value struck through and the new one after it.
  Widget _history(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final labels = {
      'description': l10n.moneyFieldName,
      'amount': l10n.moneyAmount,
      'date': l10n.moneyFieldDate,
      'category': l10n.moneyFieldCategory,
      'note': l10n.moneyFieldNote,
      'image': l10n.moneyFieldPhoto,
      'paidBy': l10n.moneyFieldPaidBy,
      'owes': l10n.moneyFieldSplit,
    };
    final edits = entry.edits;
    return MoneySection(l10n.moneyHeaderEditHistory, children: [
      for (var i = edits.length - 1; i >= 0; i--)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The editor's avatar, joined to the next (older) edit by a line.
              Column(
                children: [
                  CircleAvatar(
                    radius: 14,
                    child: Text(
                      moneyInitial(ctx.directory.properNameFor(ctx.resolve(edits[i].by))),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  if (i > 0)
                    Expanded(
                      child: Container(
                        width: 2,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        color: scheme.outlineVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: i > 0 ? 16 : 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 28,
                        child: Row(
                          children: [
                            Text(
                              ctx.nameFor(edits[i].by),
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${moneyDateLabel(edits[i].at)}, '
                              '${TimeOfDay.fromDateTime(edits[i].at).format(context)}',
                              style: theme.textTheme.bodySmall?.copyWith(color: scheme.outline),
                            ),
                          ],
                        ),
                      ),
                      for (final field in edits[i].before.keys)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 88,
                                child: Text(
                                  labels[field] ?? field,
                                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.outline),
                                ),
                              ),
                              Expanded(child: _historyChange(context, i, field)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
    ]);
  }

  /// One changed field: "old → new", with the old value struck through. A
  /// photo only says what happened to it.
  Widget _historyChange(BuildContext context, int index, String field) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final before = entry.edits[index].before[field];
    final after = entry.valueAfterEdit(index, field);
    final style = theme.textTheme.bodyMedium;
    if (field == 'image') {
      return Text(
        before == null ? l10n.moneyPhotoAdded : after == null ? l10n.moneyPhotoRemoved : l10n.moneyPhotoReplaced,
        style: style,
      );
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 2,
      children: [
        Text(
          _historyValue(field, before),
          style: style?.copyWith(
            color: scheme.outline,
            decoration: TextDecoration.lineThrough,
            decorationColor: scheme.outline,
          ),
        ),
        Icon(Icons.arrow_forward, size: 14, color: scheme.outline),
        Text(_historyValue(field, after), style: style),
      ],
    );
  }

  String _historyValue(String field, Object? value) {
    if (value == null || value == '') return '–';
    switch (field) {
      case 'amount':
        return ctx.format.format((value as num).round());
      case 'date':
        return moneyDateLabel(value as DateTime);
      case 'category':
        return moneyCategory(value as String)?.label ?? value;
      case 'paidBy':
      case 'owes':
        return [
          for (final e in (value as Map).entries)
            '${ctx.nameFor(ctx.resolve(e.key.toString()))} ${ctx.format.format((e.value as num).round())}',
        ].join(', ');
      default:
        return value.toString();
    }
  }

  Widget _actionBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MoneyActionBar(
      child: Row(
          children: [
            SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: () => _delete(context),
                style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                child: const Icon(Icons.delete_outline),
              ),
            ),
            // A recorded payment has nothing to edit: it is two people and an
            // amount, and correcting it means deleting and recording again.
            if (!_isSettlement) ...[
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: () => _edit(context),
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    label: Text(l10n.moneyEditExpense),
                  ),
                ),
              ),
            ] else
              const Spacer(),
        ],
      ),
    );
  }

  /// A name after "by": "you" for yourself (German "dir"), else the name.
  String _byName(String uid) =>
      uid == ctx.myUid ? l10n.moneyByYou : ctx.directory.properNameFor(uid);

  // ── text ──────────────────────────────────────────────────────────────────

  String _settlementTitle() {
    final from = ctx.directory
        .properNameFor(ctx.resolve(entry.settlementFrom ?? ''));
    final to =
        ctx.directory.properNameFor(ctx.resolve(entry.settlementTo ?? ''));
    return l10n.moneyPaymentTitle(from, to);
  }

  String _myLine() {
    final mine = ctx.myShareOf(entry);
    if (_isSettlement) {
      return mine > 0 ? l10n.moneyYouPaidThis : l10n.moneyYouReceivedThis;
    }
    if (mine > 0) return l10n.moneyYouGetBack(ctx.format.formatAbs(mine));
    if (mine < 0) return l10n.moneyYouOwe(ctx.format.formatAbs(mine));
    return l10n.moneyYouPaidYourShare;
  }

  /// The raw input behind a person's share, so an unequal split is explainable
  /// without opening the editor.
  String _shareHint(String personId) {
    final raw = entry.splitInput[personId];
    if (raw == null) return '';
    switch (entry.splitMode) {
      case SplitMode.shares:
        return l10n.moneyShareCount(raw, formatShareCount(raw));
      case SplitMode.percent:
        return '${(raw / 100).toStringAsFixed(2)}%';
      case SplitMode.adjustment:
        if (raw == 0) return l10n.moneyEvenShare;
        return raw > 0
            ? l10n.moneyOnTop(ctx.format.formatAbs(raw.round()))
            : l10n.moneyOff(ctx.format.formatAbs(raw.round()));
      case SplitMode.equal:
      case SplitMode.exact:
      case SplitMode.settlement:
        return '';
    }
  }

  List<MapEntry<String, int>> _sorted(Map<String, int> amounts) {
    final list = amounts.entries.toList()
      ..sort((a, b) {
        final byAmount = b.value.compareTo(a.value);
        return byAmount != 0 ? byAmount : a.key.compareTo(b.key);
      });
    return list;
  }
}
