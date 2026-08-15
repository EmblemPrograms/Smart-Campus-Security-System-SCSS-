import 'package:flutter/material.dart';

import '../models/crime_report.dart';

/// Small coloured pill that communicates a report's [ReportStatus].
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final ReportStatus status;

  Color _color(ColorScheme scheme) {
    switch (status) {
      case ReportStatus.received:
        return scheme.primary;
      case ReportStatus.underInvestigation:
        return Colors.orange.shade700;
      case ReportStatus.resolved:
        return Colors.green.shade700;
      case ReportStatus.dismissed:
        return scheme.outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color c = _color(scheme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.4)),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: c,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
