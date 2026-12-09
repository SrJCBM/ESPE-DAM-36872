import 'package:material_ui/material_ui.dart';

String dollars(int cents) => '\$${(cents / 100).toStringAsFixed(2)}';

Widget priceBadge(BuildContext context, int cents, {bool large = false}) {
  final scheme = Theme.of(context).colorScheme;
  return Container(
    padding: EdgeInsets.symmetric(
      horizontal: large ? 12 : 10,
      vertical: large ? 6 : 4,
    ),
    decoration: BoxDecoration(
      color: scheme.primaryContainer.withValues(alpha: 0.7),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      dollars(cents),
      style: TextStyle(
        fontSize: large ? 18 : 14,
        fontWeight: FontWeight.w700,
        color: scheme.onPrimaryContainer,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  );
}

Widget sectionHeader(
  BuildContext context,
  String title, {
  String? badge,
  Widget? trailing,
}) {
  final theme = Theme.of(context);
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

Widget emptyCard(
  BuildContext context,
  IconData icon,
  String title,
  String subtitle,
) {
  final scheme = Theme.of(context).colorScheme;
  return Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: scheme.primaryContainer.withValues(alpha: 0.55),
            child: Icon(icon, size: 28, color: scheme.primary),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    ),
  );
}
