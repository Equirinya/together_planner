import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';

import 'package:couple_planner/features/money/money_context.dart';
import 'package:couple_planner/features/money/models/money_entry.dart';
import 'package:couple_planner/features/money/pages/person_detail_page.dart';
import 'package:couple_planner/features/money/services/balance_engine.dart';
import 'package:couple_planner/core/version_gate.dart';
import 'package:couple_planner/features/money/services/settlement_solver.dart';
import 'package:couple_planner/features/money/widgets/money_ui.dart';
import 'package:couple_planner/core/widgets/readable_width.dart';
import 'package:couple_planner/core/language.dart';

/// Shows the shortest set of payments that clears every balance, and lets a
/// payment be recorded once it has actually happened.
///
/// Only the simplified plan is shown — never the raw "who owes whom", which
/// would be a second, contradictory answer to the same question. The cost of
/// that choice is that a suggested payment can be between two people who never
/// bought anything from each other, so every payment can be expanded to show
/// exactly which expenses it is settling.
class SettleUpPage extends StatefulWidget {
  const SettleUpPage({super.key, required this.ctx});

  final MoneyContext ctx;

  @override
  State<SettleUpPage> createState() => _SettleUpPageState();
}

class _SettleUpPageState extends State<SettleUpPage> {
  bool _onlyMine = true;
  bool _busy = false;

  // The totals card counts since the last settle-up, or with [_allTime] every
  // expense ever. The ones from before the settle-up are only loaded the first
  // time "All time" is picked.
  bool _allTime = false;
  List<MoneyEntry>? _earlierEntries;

  /// Computed once, not per build: the exact solver is O(3^n) and would
  /// otherwise re-run on every frame, including each flick of the filter
  /// switch. The ledger this page was opened with does not change under it.
  late final SettlementPlan _plan = minimalSettlement(
    widget.ctx.ledger.net,
    shuffle: shuffleSettlement.value,
  );

  MoneyContext get ctx => widget.ctx;

  Future<void> _record(Payment payment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.moneyRecordPaymentQuestion),
        content: Text(l10n.moneyRecordPaymentBody(
          ctx.directory.properNameFor(payment.from),
          ctx.directory.properNameFor(payment.to),
          ctx.format.format(payment.amount),
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.moneyRecord),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      await ctx.repo.saveSettlement(
        from: payment.from,
        to: payment.to,
        amount: payment.amount,
        currency: ctx.currency,
        date: DateTime.now(),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.moneyRecordPaymentFailed)),
      );
    }
  }

  Future<void> _recordManual() async {
    final result = await showDialog<_ManualPayment>(
      context: context,
      builder: (context) => _ManualPaymentDialog(ctx: ctx),
    );
    if (result == null) return;
    setState(() => _busy = true);
    try {
      await ctx.repo.saveSettlement(
        from: result.from,
        to: result.to,
        amount: result.amount,
        currency: ctx.currency,
        date: result.date,
        note: result.note,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.moneyRecordPaymentFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    final visible = _onlyMine
        ? plan.payments
            .where((p) => p.from == ctx.myUid || p.to == ctx.myUid)
            .toList()
        : plan.payments;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.moneySettleUp)),
      body: ReadableWidth(child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _myTotals(),
          ..._balances(),
          if (plan.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
              child: Column(
                children: [
                  const Icon(Icons.check_circle_outline, size: 40),
                  const SizedBox(height: 12),
                  Text(l10n.moneyEveryoneSettledSentence, textAlign: TextAlign.center),
                ],
              ),
            )
          else ...[
            // No sentence restating the plan: the cards below already say how
            // many payments there are and who makes them.
            MoneyListHeader(l10n.moneyHeaderPayments),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              visualDensity: VisualDensity.compact,
              dense: true,
              title: Text(l10n.moneyOnlyMyPayments,
                  style: const TextStyle(fontSize: 14)),
              value: _onlyMine,
              onChanged: (v) => setState(() => _onlyMine = v),
            ),
            if (visible.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.moneyNoPaymentsForYou,
                    textAlign: TextAlign.center),
              ),
            for (final payment in visible) _paymentCard(payment, plan),
          ],
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(l10n.moneyRecordAPayment),
            subtitle: Text(l10n.moneyRecordAPaymentHint),
            onTap: _busy ? null : _recordManual,
          ),
        ],
      )),
    );
  }

  /// What this expense list has actually cost the person reading it, and what
  /// the whole group spent.
  ///
  /// The balance answers "am I owed or do I owe", which is not the same
  /// question as "what have I spent". Both sit here because the difference
  /// between them IS the balance underneath. Once the group has settled up,
  /// the figures can count from then or over all time.
  Widget _myTotals() {
    final settledAt = ctx.settledAt;
    final entries = _allTime && _earlierEntries != null
        ? [...ctx.entries, ..._earlierEntries!]
        : ctx.entries;
    final totals = expenseTotalsFor(entries, ctx.myUid, ctx.resolve);
    var groupSpent = 0;
    for (final entry in entries) {
      if (entry.type == MoneyEntryType.expense && entry.isValid) groupSpent += entry.amount;
    }
    // Without a settle-up there is nothing else to switch to.
    if (groupSpent == 0 && settledAt == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final loading = _allTime && _earlierEntries == null;

    Widget figure(String label, int amount) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: scheme.outline),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  loading ? '…' : ctx.format.format(amount),
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // What the figures count: since the last settle-up, or everything.
            Row(
              children: [
                Expanded(child: Text(l10n.moneyHeaderSpending, style: moneyLabelStyle(context))),
                // The period as quiet text with a menu, like a finance app's
                // statement period, rather than a control that competes with
                // the figures.
                if (settledAt != null)
                  PopupMenuButton<bool>(
                    key: const ValueKey('spending-period'),
                    initialValue: _allTime,
                    tooltip: l10n.moneyChoosePeriod,
                    position: PopupMenuPosition.under,
                    onSelected: (allTime) async {
                      setState(() => _allTime = allTime);
                      if (!allTime || _earlierEntries != null) return;
                      try {
                        // The same checkpoint ctx.entries were loaded after,
                        // so the two lists together hold every entry once.
                        final earlier = await ctx.repo.loadSettledEntries(settledAt);
                        if (mounted) setState(() => _earlierEntries = earlier);
                      } catch (_) {
                        if (!mounted) return;
                        setState(() => _allTime = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.moneyLoadEarlierFailed)),
                        );
                      }
                    },
                    itemBuilder: (_) => [
                      for (final (allTime, label) in [
                        (false, l10n.moneySinceSettleUp(moneyDateLabel(settledAt.toDate(), relative: false))),
                        (true, l10n.moneyAllTime),
                      ])
                        PopupMenuItem(
                          value: allTime,
                          child: Row(
                            children: [
                              Expanded(child: Text(label)),
                              const SizedBox(width: 12),
                              Icon(Icons.check,
                                  size: 18,
                                  color: allTime == _allTime ? scheme.primary : Colors.transparent),
                            ],
                          ),
                        ),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _allTime ? l10n.moneyAllTime : l10n.moneySince(moneyDateLabel(settledAt.toDate(), relative: false)),
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(color: scheme.primary),
                          ),
                          Icon(Icons.expand_more, size: 18, color: scheme.primary),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                figure(l10n.moneyFigureYouPaid, totals.paid),
                figure(l10n.moneyFigureYourShare, totals.share),
                figure(l10n.moneyFigureGroupSpent, groupSpent),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Who is up and who is down. This lives here rather than on the Money tab
  /// so the state and the plan that resolves it are read together.
  List<Widget> _balances() {
    final open = ctx.ledger.openIdentities;
    if (open.isEmpty) return const [];
    return [
      MoneyListHeader(l10n.moneyHeaderBalances),
      for (final id in open)
        ListTile(
          leading: CircleAvatar(
            child: Text(moneyInitial(ctx.directory.properNameFor(id))),
          ),
          title: Text(ctx.directory.properNameFor(id)),
          subtitle: ctx.directory.isFormer(id)
              ? Text(l10n.moneyNoLongerInGroup)
              : null,
          trailing: Text(
            ctx.format.formatAbs(ctx.netFor(id)),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: ctx.netFor(id) > 0
                  ? Colors.green.shade700
                  : Theme.of(context).colorScheme.error,
            ),
          ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PersonDetailPage(ctx: ctx, identity: id),
            ),
          ),
        ),
      const Divider(height: 24),
    ];
  }

  Widget _paymentCard(Payment payment, SettlementPlan plan) {
    final from = ctx.directory.properNameFor(payment.from);
    final to = ctx.directory.properNameFor(payment.to);
    final youPay = payment.from == ctx.myUid;
    final youReceive = payment.to == ctx.myUid;

    // The plain up/down arrows read as sorting rather than money, and the old
    // either/or gave a payment between two other people a "money coming in"
    // arrow as though it involved them. A banknote with an arrow leaving or
    // arriving says what a settle-up payment actually is; one that is nobody's
    // business but the other two gets the neutral transfer glyph.
    final icon = youPay
        ? MdiIcons.bankTransferOut
        : youReceive
            ? MdiIcons.bankTransferIn
            : MdiIcons.bankTransfer;

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(child: Icon(icon)),
            title: Text(
              youPay
                  ? l10n.moneyYouPay(to)
                  : (youReceive ? l10n.moneyPaysYou(from) : l10n.moneyPays(from, to)),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            trailing: Text(
              ctx.format.format(payment.amount),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          _derivation(payment, plan),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Row(
              children: [
                const Spacer(),
                FilledButton.tonal(
                  onPressed: _busy ? null : () => _record(payment),
                  child: Text(l10n.moneyMarkAsPaid),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// "What does this payment cover?" — the payer's actual, un-simplified debts
  /// and credits, with the expenses that produced them.
  Widget _derivation(Payment payment, SettlementPlan plan) {
    final debtor = payment.from;
    final lines = <_DerivationLine>[];

    (ctx.ledger.owes[debtor] ?? const <String, int>{}).forEach((creditor, amount) {
      lines.add(_DerivationLine(
        text: _oweLine(debtor, creditor),
        amount: amount,
        sources: ctx.ledger.sourcesFor(debtor, creditor),
      ));
    });
    ctx.ledger.owes.forEach((other, owed) {
      final amount = owed[debtor];
      if (other == debtor || amount == null || amount <= 0) return;
      lines.add(_DerivationLine(
        text: _oweLine(other, debtor),
        amount: -amount,
        sources: ctx.ledger.sourcesFor(other, debtor),
      ));
    });
    lines.sort((a, b) => b.amount.abs().compareTo(a.amount.abs()));

    if (lines.isEmpty) return const SizedBox.shrink();

    final paymentsByDebtor =
        plan.payments.where((p) => p.from == debtor).length;

    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
      title: Text(l10n.moneyWhatDoesThisCover, style: const TextStyle(fontSize: 13)),
      children: [
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(line.text)),
                    Text(
                      (line.amount < 0 ? '- ' : '') +
                          ctx.format.formatAbs(line.amount),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                for (final source in line.sources.take(6))
                  Padding(
                    padding: const EdgeInsets.only(left: 12, top: 2),
                    child: Text(
                      '${source.isSettlement ? l10n.moneyPayment : (source.description.isEmpty ? l10n.moneyExpense : source.description)}'
                      ' · ${ctx.format.format(source.amount)}',
                      style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.outline),
                    ),
                  ),
                if (line.sources.length > 6)
                  Padding(
                    padding: const EdgeInsets.only(left: 12, top: 2),
                    child: Text(l10n.moneyAndMore(line.sources.length - 6),
                        style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.outline)),
                  ),
              ],
            ),
          ),
        if (paymentsByDebtor > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              l10n.moneySettledByOthers(paymentsByDebtor - 1),
              style: TextStyle(
                  fontSize: 12, color: Theme.of(context).colorScheme.outline),
            ),
          ),
      ],
    );
  }

  /// "You owe Anna", "Anna owes you" or "Anna owes Ben".
  String _oweLine(String debtor, String creditor) {
    if (debtor == ctx.myUid) return l10n.moneyYouOweName(ctx.directory.properNameFor(creditor));
    if (creditor == ctx.myUid) return l10n.moneyNameOwesYou(ctx.directory.properNameFor(debtor));
    return l10n.moneyNameOwesName(
        ctx.directory.properNameFor(debtor), ctx.directory.properNameFor(creditor));
  }
}

class _DerivationLine {
  const _DerivationLine({
    required this.text,
    required this.amount,
    required this.sources,
  });

  final String text;
  final int amount;
  final List<DebtSource> sources;
}

// ── manual payment ──────────────────────────────────────────────────────────

class _ManualPayment {
  const _ManualPayment({
    required this.from,
    required this.to,
    required this.amount,
    required this.date,
    this.note,
  });

  final String from;
  final String to;
  final int amount;
  final DateTime date;
  final String? note;
}

class _ManualPaymentDialog extends StatefulWidget {
  const _ManualPaymentDialog({required this.ctx});

  final MoneyContext ctx;

  @override
  State<_ManualPaymentDialog> createState() => _ManualPaymentDialogState();
}

class _ManualPaymentDialogState extends State<_ManualPaymentDialog> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  late String _from = widget.ctx.myUid;
  late String _to;
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    final others = widget.ctx.directory.selectable
        .where((id) => id != widget.ctx.myUid)
        .toList();
    _to = others.isEmpty ? widget.ctx.myUid : others.first;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.ctx;
    // A hidden member may still have a balance to settle, so whoever is
    // already picked keeps a row even when `selectable` leaves them out.
    final people = {...ctx.directory.selectable, _from, _to}.toList();
    final amount = ctx.format.parse(_amountCtrl.text) ?? 0;
    final valid = amount > 0 && _from != _to;

    return AlertDialog(
      title: Text(l10n.moneyRecordAPayment),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _from,
              decoration: InputDecoration(labelText: l10n.moneyFrom),
              items: [
                for (final id in people)
                  DropdownMenuItem(value: id, child: Text(ctx.nameFor(id))),
              ],
              onChanged: (v) => setState(() => _from = v ?? _from),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _to,
              decoration: InputDecoration(labelText: l10n.moneyTo),
              items: [
                for (final id in people)
                  DropdownMenuItem(value: id, child: Text(ctx.nameFor(id))),
              ],
              onChanged: (v) => setState(() => _to = v ?? _to),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
              ],
              decoration: InputDecoration(
                labelText: l10n.moneyAmount,
                prefixText: '${ctx.format.symbol} ',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.moneyNoteOptional),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setState(() => _date = picked);
                },
                icon: const Icon(Icons.event_outlined, size: 18),
                label: Text('${_date.day}.${_date.month}.${_date.year}'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: valid
              ? () => Navigator.of(context).pop(_ManualPayment(
                    from: _from,
                    to: _to,
                    amount: amount,
                    date: _date,
                    note: _noteCtrl.text,
                  ))
              : null,
          child: Text(l10n.moneyRecord),
        ),
      ],
    );
  }
}
