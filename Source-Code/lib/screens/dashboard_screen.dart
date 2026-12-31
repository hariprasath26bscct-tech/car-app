import 'package:material_ui/material_ui.dart';

import '../models/fare_check.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigate,
    required this.isDarkMode,
    required this.onToggleDarkMode,
    required this.trustedContact,
    required this.onSos,
    this.recentCheck,
  });

  final ValueChanged<int> onNavigate;
  final bool isDarkMode;
  final VoidCallback onToggleDarkMode;
  final String? trustedContact;
  final VoidCallback onSos;
  final FareCheck? recentCheck;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD229),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.local_taxi_rounded,
                  color: Color(0xFF171717),
                  size: 29,
                ),
              ),
              const SizedBox(width: 13),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Fair Auto',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Your ride, your fare confidence',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
              const Spacer(),
              IconButton(
                onPressed: onToggleDarkMode,
                tooltip: isDarkMode
                    ? 'Switch to light mode'
                    : 'Switch to dark mode',
                icon: Icon(
                  isDarkMode
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            color: const Color(0xFF8B1E1E),
            child: ListTile(
              onTap: onSos,
              leading: const Icon(
                Icons.sos_rounded,
                color: Colors.white,
                size: 30,
              ),
              title: const Text(
                'SOS · Share my location',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                trustedContact == null || trustedContact!.isEmpty
                    ? 'Set a trusted contact in Help first'
                    : 'Opens a message draft to your trusted contact',
                style: const TextStyle(color: Colors.white),
              ),
              trailing: const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 34),
          Text(
            'How can we help?',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 7),
          Text(
            'Choose what you need for your auto ride.',
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _HomeAction(
                  icon: Icons.calculate_rounded,
                  title: 'Calculator fare',
                  subtitle: 'Check a quoted fare',
                  color: const Color(0xFFFFD229),
                  onTap: () => onNavigate(1),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _HomeAction(
                  icon: Icons.tune_rounded,
                  title: 'Tariff setting',
                  subtitle: 'Set your local rates',
                  color: const Color(0xFFEBE6D8),
                  onTap: () => onNavigate(2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HomeAction(
                  icon: Icons.history_rounded,
                  title: 'History',
                  subtitle: 'See recent checks',
                  color: const Color(0xFFFFE88A),
                  onTap: () => onNavigate(3),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _HomeAction(
                  icon: Icons.support_agent_rounded,
                  title: 'Help',
                  subtitle: 'How estimates work',
                  color: const Color(0xFFEBE6D8),
                  onTap: () => onNavigate(4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (recentCheck != null)
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFE7F2E8),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    color: colors.primary,
                  ),
                ),
                title: Text(
                  'Last check · ${recentCheck!.verdictLabel}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${recentCheck!.origin} → ${recentCheck!.destination}',
                ),
                trailing: Text(
                  '₹${recentCheck!.estimatedFare.toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline_rounded, color: colors.primary),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Tip: Set minimum fare, distance, night, and waiting rates for a more useful estimate.',
                      style: TextStyle(height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          Text(
            'Estimates are a guide, not an official fare quote. Local rules and extra charges may vary.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _HomeAction extends StatelessWidget {
  const _HomeAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: const Color(0xFF171717), size: 25),
              ),
              const SizedBox(height: 17),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: const Color(0xFF49453A)),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
