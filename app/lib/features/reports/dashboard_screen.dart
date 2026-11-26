import 'package:audit_core/audit_core.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/widgets/messages.dart';
import '../audits/presentation/sync_status_chip.dart';
import '../sync/sync_engine.dart';
import 'dashboard_providers.dart';

/// How things are going: totals, trend, weak spots, open actions.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  var _days = 30;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dashboardProvider(_days));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: const [SyncStatusChip(), SizedBox(width: 8)],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(syncEngineProvider.notifier).sync();
          ref.invalidate(dashboardProvider(_days));
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7 days')),
                ButtonSegment(value: 30, label: Text('30 days')),
                ButtonSegment(value: 90, label: Text('90 days')),
              ],
              selected: {_days},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _days = s.single),
            ),
            const SizedBox(height: 12),
            ...data.when(
              loading: () => [
                const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (e, _) => [EmptyState(icon: Icons.error_outline, title: errorText(e))],
              data: (d) => _content(context, d),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, DashboardData data) {
    final s = data.summary;
    final text = Theme.of(context).textTheme;
    return [
      if (data.offline)
        Card(
          color: Theme.of(context).colorScheme.tertiaryContainer,
          child: const ListTile(
            leading: Icon(Icons.cloud_off),
            title: Text('Offline: figures from the audits on this phone'),
          ),
        ),
      const SizedBox(height: 8),
      // Two tiles per row; each tile's CONTENT sets its height (a fixed
      // aspect ratio overflows with large text sizes).
      LayoutBuilder(
        builder: (context, constraints) {
          final width = (constraints.maxWidth - 8) / 2;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tile in [
                _StatTile(label: 'Audits submitted', value: '${s.audits}'),
                _StatTile(
                  label: 'Average score',
                  value: s.averageScore == null ? '–' : formatPercent(s.averageScore!),
                ),
                _StatTile(label: 'Auto-failed', value: '${s.autoFailed}', warn: s.autoFailed > 0),
                _StatTile(
                  label: 'Overdue actions',
                  value: '${s.actions['overdue'] ?? 0}',
                  warn: (s.actions['overdue'] ?? 0) > 0,
                ),
              ])
                SizedBox(width: width, child: tile),
            ],
          );
        },
      ),
      const SizedBox(height: 20),
      Text('Audits per week', style: text.titleMedium),
      const SizedBox(height: 12),
      _WeeklyChart(weeks: s.weekly),
      if (s.byGrade.isNotEmpty) ...[
        const SizedBox(height: 20),
        Text('Grades', style: text.titleMedium),
        for (final g in s.byGrade)
          _RankedBar(label: g.label, value: g.count / s.audits, trailing: '${g.count}'),
      ],
      if (s.bySite.isNotEmpty) ...[
        const SizedBox(height: 20),
        Text('Sites, weakest first', style: text.titleMedium),
        for (final site in s.bySite)
          _RankedBar(
            label: '${site.label} (${site.count})',
            value: (site.average ?? 0) / 100,
            trailing: site.average == null ? '–' : formatPercent(site.average!),
          ),
      ],
      if (s.failingQuestions.isNotEmpty) ...[
        const SizedBox(height: 20),
        Text('Most failed questions', style: text.titleMedium),
        for (final q in s.failingQuestions)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(q.label),
            subtitle: Text(q.formTitle),
            trailing: Text('${q.failed} of ${q.answered}', style: text.titleSmall),
          ),
      ],
      const SizedBox(height: 20),
      Text('Corrective actions', style: text.titleMedium),
      Wrap(
        spacing: 8,
        children: [
          Chip(label: Text('Open ${s.actions['open'] ?? 0}')),
          Chip(label: Text('In progress ${s.actions['in_progress'] ?? 0}')),
          Chip(label: Text('To check ${s.actions['submitted'] ?? 0}')),
          Chip(label: Text('Done ${s.actions['done'] ?? 0}')),
        ],
      ),
    ];
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, this.warn = false});

  final String label;
  final String value;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(color: warn ? scheme.error : null, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RankedBar extends StatelessWidget {
  const _RankedBar({required this.label, required this.value, required this.trailing});

  final String label;
  final double value;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
              Text(trailing, style: Theme.of(context).textTheme.titleSmall),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value.clamp(0, 1),
              minHeight: 8,
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  const _WeeklyChart({required this.weeks});

  final List<WeekBucket> weeks;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final highest = weeks.fold(0, (m, w) => w.count > m ? w.count : m);
    final label = Theme.of(context).textTheme.labelSmall;
    return Semantics(
      label:
          'Audits per week: ${weeks.map((w) => '${formatDate(w.weekStart)}: ${w.count}').join(', ')}',
      child: SizedBox(
        height: 180,
        child: BarChart(
          BarChartData(
            maxY: (highest == 0 ? 4 : highest * 1.25).toDouble(),
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) => FlLine(color: scheme.outlineVariant, strokeWidth: 1),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  interval: highest <= 4 ? 1 : null,
                  getTitlesWidget: (v, meta) => SideTitleWidget(
                    meta: meta,
                    child: Text('${v.round()}', style: label),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 24,
                  getTitlesWidget: (v, meta) {
                    final i = v.toInt();
                    // Label every other week when there are many.
                    if (i >= weeks.length || (weeks.length > 6 && i.isOdd)) {
                      return const SizedBox.shrink();
                    }
                    final d = weeks[i].weekStart;
                    return SideTitleWidget(
                      meta: meta,
                      child: Text('${d.day}/${d.month}', style: label),
                    );
                  },
                ),
              ),
            ),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => scheme.inverseSurface,
                getTooltipItem: (group, _, rod, _) {
                  final w = weeks[group.x];
                  return BarTooltipItem(
                    '${w.count} audit${w.count == 1 ? '' : 's'}${w.average == null ? '' : '\navg ${formatPercent(w.average!)}'}',
                    TextStyle(color: scheme.onInverseSurface),
                  );
                },
              ),
            ),
            barGroups: [
              for (final (i, w) in weeks.indexed)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: w.count.toDouble(),
                      width: weeks.length > 8 ? 8 : 18,
                      color: scheme.primary,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
