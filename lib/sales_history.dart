import 'package:flutter/material.dart';

import 'collections_api.dart';
import 'period_totals_panel.dart' show formatAmount;

/// Adds two stored amounts on their text, so a yearly total stays exact.
String addAmounts(String left, String right) {
  String clean(String value) => RegExp(r'^-?\d+(\.\d+)?$').hasMatch(value)
      ? value
      : (num.tryParse(value) ?? 0).toString();
  final a = clean(left), b = clean(right);
  int decimals(String value) =>
      value.contains('.') ? value.split('.')[1].length : 0;
  final scale = decimals(a) > decimals(b) ? decimals(a) : decimals(b);
  BigInt scaled(String value) {
    final parts = value.replaceFirst('-', '').split('.');
    final big = BigInt.parse(
      parts[0] + (parts.length > 1 ? parts[1] : '').padRight(scale, '0'),
    );
    return value.startsWith('-') ? -big : big;
  }

  final total = scaled(a) + scaled(b);
  final digits = total.abs().toString().padLeft(scale + 1, '0');
  final text = scale == 0
      ? digits
      : '${digits.substring(0, digits.length - scale)}.${digits.substring(digits.length - scale)}'
            .replaceFirst(RegExp(r'\.?0+$'), '');
  return '${total.isNegative ? '-' : ''}$text';
}

const _monthsEn = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _monthsFr = [
  'Janvier',
  'Février',
  'Mars',
  'Avril',
  'Mai',
  'Juin',
  'Juillet',
  'Août',
  'Septembre',
  'Octobre',
  'Novembre',
  'Décembre',
];

typedef SalesYear = ({String year, String total, List<String?> months});

/// Turns "YYYY-MM" sums into years (most recent first), each with its twelve months.
List<SalesYear> salesByYear(List<({String group, String value})> rows) {
  final years = <String, ({List<String?> months, List<String> total})>{};
  for (final row in rows) {
    final match = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(row.group);
    if (match == null) continue;
    final year = years.putIfAbsent(
      match.group(1)!,
      () => (months: List<String?>.filled(12, null), total: ['0']),
    );
    final index = int.parse(match.group(2)!) - 1;
    year.months[index] = addAmounts(year.months[index] ?? '0', row.value);
    year.total[0] = addAmounts(year.total[0], row.value);
  }
  final keys = years.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final key in keys)
      (year: key, total: years[key]!.total[0], months: years[key]!.months),
  ];
}

/// Sales of every year and of each month of the chosen year, from one sum grouped by month.
class SalesHistory extends StatefulWidget {
  const SalesHistory({
    super.key,
    required this.api,
    required this.collectionId,
    required this.formatId,
    required this.dateFieldId,
    required this.amountFieldId,
    required this.unit,
    required this.french,
    required this.refreshKey,
  });

  final CollectionsApi api;
  final String collectionId, formatId, dateFieldId, amountFieldId, unit;
  final bool french;
  final Object? refreshKey;

  @override
  State<SalesHistory> createState() => _SalesHistoryState();
}

class _SalesHistoryState extends State<SalesHistory> {
  List<SalesYear>? _years;
  String? _chosen;
  bool _failed = false;
  int _generation = 0;

  bool get _fr => widget.french;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(SalesHistory oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collectionId != widget.collectionId ||
        !identical(oldWidget.refreshKey, widget.refreshKey)) {
      _load();
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    try {
      final result = await widget.api.analyse(widget.collectionId, {
        'formatId': widget.formatId,
        'fieldId': widget.amountFieldId,
        'dateFieldId': widget.dateFieldId,
        'groupBy': 'MONTH',
        'operation': 'SUM',
        'measureKind': 'EVENT',
      });
      final rows = (result['rows'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(
            (row) => (
              group: row['group'] as String? ?? '',
              value: row['value'] as String? ?? '0',
            ),
          )
          .toList();
      if (!mounted || generation != _generation) return;
      setState(() {
        _years = salesByYear(rows);
        _failed = false;
      });
    } catch (_) {
      if (mounted && generation == _generation) setState(() => _failed = true);
    }
  }

  String _shown(String value) =>
      '${formatAmount(value, french: _fr)}${widget.unit}';

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    const tabular = [FontFeature.tabularFigures()];
    final title = Text(
      _fr ? 'Ventes par année et par mois' : 'Sales by year and month',
      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    );
    Widget frame(List<Widget> children) => Semantics(
      container: true,
      label: _fr ? 'Ventes par année et par mois' : 'Sales by year and month',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [title, const SizedBox(height: 12), ...children],
      ),
    );

    if (_failed) {
      return frame([
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              _fr
                  ? 'L’historique n’a pas pu être chargé.'
                  : 'The history could not be loaded.',
              style: muted,
            ),
            TextButton(
              onPressed: _load,
              child: Text(_fr ? 'Réessayer' : 'Retry'),
            ),
          ],
        ),
      ]);
    }
    final years = _years;
    if (years == null) return frame([Text('…', style: muted)]);
    if (years.isEmpty) {
      return frame([
        Text(
          _fr
              ? 'Enregistrez un premier bilan du jour : les totaux de chaque mois et de chaque année apparaîtront ici.'
              : 'Save a first day’s sales: the totals of each month and each year will appear here.',
          style: muted,
        ),
      ]);
    }

    final now = DateTime.now();
    final year =
        years.where((item) => item.year == _chosen).firstOrNull ??
        years.where((item) => item.year == '${now.year}').firstOrNull ??
        years.first;
    // The current year stops at this month (or the last month with sales); other years show all twelve.
    final lastFilled = year.months.lastIndexWhere((value) => value != null);
    final shownMonths = year.year == '${now.year}'
        ? (now.month - 1 > lastFilled ? now.month - 1 : lastFilled) + 1
        : 12;
    final peak = year.months.fold<double>(0, (max, value) {
      final number = double.tryParse(value ?? '0') ?? 0;
      return number > max ? number : max;
    });
    String monthName(int index) => (_fr ? _monthsFr : _monthsEn)[index];

    return frame([
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final item in years)
            _YearChip(
              year: item.year,
              total: _shown(item.total),
              selected: item.year == year.year,
              onTap: () => setState(() => _chosen = item.year),
            ),
        ],
      ),
      const SizedBox(height: 12),
      // One table, so every bar starts and ends at the same place.
      Table(
        columnWidths: const {
          0: FixedColumnWidth(92),
          1: FlexColumnWidth(),
          2: IntrinsicColumnWidth(),
        },
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          for (var index = 0; index < shownMonths; index++)
            TableRow(
              children: [
                SizedBox(
                  height: 34,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(monthName(index), style: text.bodyMedium),
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: peak > 0
                        ? (double.tryParse(year.months[index] ?? '0') ?? 0) /
                              peak
                        : 0,
                    minHeight: 8,
                    backgroundColor: colors.primary.withValues(alpha: 0.12),
                    color: colors.primary,
                    semanticsLabel: monthName(index),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: Text(
                    year.months[index] == null
                        ? '—'
                        : _shown(year.months[index]!),
                    textAlign: TextAlign.right,
                    style: year.months[index] == null
                        ? muted
                        : text.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: tabular,
                          ),
                  ),
                ),
              ],
            ),
        ],
      ),
    ]);
  }
}

class _YearChip extends StatelessWidget {
  const _YearChip({
    required this.year,
    required this.total,
    required this.selected,
    required this.onTap,
  });

  final String year, total;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? colors.primary.withValues(alpha: 0.12)
            : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    year,
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    total,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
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
}
