import 'package:flutter/material.dart';
import 'package:pvm/core/theme/app_theme.dart';
import 'package:pvm/core/utils/formatters.dart';
import 'package:pvm/features/dashboard/data/repositories/dashboard_repository.dart';
import 'package:pvm/features/dashboard/domain/entities/dashboard_stats.dart';
import 'package:pvm/features/dashboard/presentation/widgets/income_bar_chart.dart';
import 'package:pvm/features/dashboard/presentation/widgets/top_products_list.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _repository = const DashboardRepository();

  DashboardPeriod _period = DashboardPeriod.week;
  late Future<DashboardStats> _statsFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = _repository.fetchStats(_period);
  }

  void _changePeriod(DashboardPeriod period) {
    setState(() {
      _period = period;
      _statsFuture = _repository.fetchStats(period);
    });
  }

  void _reload() {
    setState(() {
      _statsFuture = _repository.fetchStats(_period);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Estadísticas'),
        backgroundColor: PosColors.background,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: SegmentedButton<DashboardPeriod>(
                    segments: [
                      for (final period in DashboardPeriod.values)
                        ButtonSegment(value: period, label: Text(period.label)),
                    ],
                    selected: {_period},
                    onSelectionChanged: (selection) =>
                        _changePeriod(selection.first),
                  ),
                ),
                const SizedBox(height: 16),
                FutureBuilder<DashboardStats>(
                  future: _statsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const SizedBox(
                        height: 240,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snapshot.hasError) {
                      return SizedBox(
                        height: 240,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('No se pudieron cargar las estadísticas.'),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _reload,
                                child: const Text('Reintentar'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return _buildContent(snapshot.data!);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(DashboardStats stats) {
    if (!stats.hasSales) {
      return const _EmptyState();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStatCards(stats),
        const SizedBox(height: 16),
        _Card(
          title: 'Ingresos por día',
          child: SizedBox(height: 260, child: IncomeBarChart(days: stats.days)),
        ),
        const SizedBox(height: 16),
        _Card(
          title: 'Productos más vendidos',
          child: TopProductsList(products: stats.topProducts),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildStatCards(DashboardStats stats) {
    final cards = [
      _StatCard(
        icon: Icons.payments_outlined,
        label: 'Ingresos',
        value: Formatters.currency(stats.totalCents / 100),
      ),
      _StatCard(
        icon: Icons.receipt_long_outlined,
        label: 'Ventas',
        value: '${stats.salesCount}',
      ),
      _StatCard(
        icon: Icons.trending_up,
        label: 'Ticket promedio',
        value: Formatters.currency(stats.averageTicketCents / 100),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 620) {
          return Row(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: cards[i]),
              ],
            ],
          );
        }

        return Column(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              cards[i],
            ],
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PosColors.keyBorder),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: scheme.primaryContainer,
            child: Icon(icon, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.bodyMedium?.copyWith(
                    color: PosColors.fieldLabel,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PosColors.keyBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 240,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bar_chart, size: 64, color: scheme.outline),
            const SizedBox(height: 12),
            Text(
              'No hay ventas en este periodo.',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: scheme.outline,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}