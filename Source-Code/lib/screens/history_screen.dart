import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/fare_check.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.checks,
    required this.onDelete,
  });

  final List<FareCheck> checks;
  final Future<bool> Function(FareCheck) onDelete;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<FareCheck> get _filteredChecks {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return widget.checks;
    return widget.checks.where((check) {
      final date = _formatDate(check.checkedAt);
      final searchable = [
        check.origin,
        check.destination,
        date,
        check.distanceKm.toStringAsFixed(2),
        check.amountPaid.toStringAsFixed(2),
        check.estimatedFare.toStringAsFixed(2),
        check.verdictLabel,
      ].join(' ').toLowerCase();
      return searchable.contains(query);
    }).toList();
  }

  Future<void> _confirmDelete(FareCheck check) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this trip?'),
        content: Text(
          '${check.origin} → ${check.destination} will be removed from trip history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final deleted = await widget.onDelete(check);
    if (!mounted || deleted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Trip could not be deleted. Please try again.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final filtered = _filteredChecks;
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search trips',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: widget.checks.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 52,
                            color: colors.primary,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'No trips saved yet',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Checked trips will appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  )
                : filtered.isEmpty
                ? Center(
                    child: Text(
                      'No trips match “$_query”.',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    children: [
                      _MonthlySpendingChart(checks: widget.checks),
                      const SizedBox(height: 8),
                      for (final check in filtered) ...[
                        _TripHistoryCard(
                          check: check,
                          onDelete: () => _confirmDelete(check),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _TripHistoryCard extends StatelessWidget {
  const _TripHistoryCard({required this.check, required this.onDelete});

  final FareCheck check;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isOvercharged = check.verdict == FareVerdict.overcharged;
    final color = isOvercharged ? const Color(0xFFB54735) : colors.primary;
    return Card(
      child: ListTile(
        isThreeLine: true,
        contentPadding: const EdgeInsets.only(
          left: 14,
          right: 8,
          top: 5,
          bottom: 5,
        ),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(
            isOvercharged ? Icons.trending_up_rounded : Icons.check_rounded,
            color: color,
          ),
        ),
        title: Text(
          '${check.origin} → ${check.destination}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${_formatDate(check.checkedAt)} · ${check.distanceKm.toStringAsFixed(2)} km · ${check.verdictLabel}\nPaid ₹${check.amountPaid.toStringAsFixed(2)} · Est. ₹${check.estimatedFare.toStringAsFixed(2)}',
          maxLines: 3,
        ),
        trailing: IconButton(
          onPressed: onDelete,
          tooltip: 'Delete trip',
          icon: const Icon(Icons.delete_outline_rounded),
        ),
      ),
    );
  }
}

class _MonthlySpendingChart extends StatelessWidget {
  const _MonthlySpendingChart({required this.checks});

  final List<FareCheck> checks;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final months = List.generate(
      6,
      (index) => DateTime(now.year, now.month - 5 + index),
    );
    final totals = months.map((month) {
      return checks
          .where(
            (check) =>
                check.checkedAt.year == month.year &&
                check.checkedAt.month == month.month,
          )
          .fold<double>(0, (total, check) => total + check.amountPaid);
    }).toList();
    final maximum = totals.reduce(math.max);
    final currentTotal = totals.last;
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Monthly auto spending',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            const SizedBox(height: 3),
            Text(
              'This month · ₹${currentTotal.toStringAsFixed(0)} paid',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 112,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var index = 0; index < months.length; index++)
                    Expanded(
                      child: _MonthBar(
                        month: months[index],
                        total: totals[index],
                        maximum: maximum,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthBar extends StatelessWidget {
  const _MonthBar({
    required this.month,
    required this.total,
    required this.maximum,
  });

  final DateTime month;
  final double total;
  final double maximum;

  @override
  Widget build(BuildContext context) {
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final barHeight = maximum == 0 ? 3.0 : math.max(3.0, total / maximum * 66);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        children: [
          Text(
            _compactAmount(total),
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: 22,
                height: barHeight,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD229),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            monthNames[month.month - 1],
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

String _formatDate(DateTime date) {
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
}

String _compactAmount(double amount) {
  if (amount >= 100000) return '₹${(amount / 100000).toStringAsFixed(1)}L';
  if (amount >= 1000) return '₹${(amount / 1000).toStringAsFixed(1)}k';
  return '₹${amount.toStringAsFixed(0)}';
}
