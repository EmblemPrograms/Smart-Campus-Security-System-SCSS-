import 'package:flutter/material.dart';

import '../models/crime_report.dart';
import '../utils/app_icons.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';
import '../utils/palette.dart';
import 'map_preview.dart';
import 'status_badge.dart';

/// Compact summary of a report used in the "My Reports" list.
class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.report, required this.onTap});

  final CrimeReport report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Builder(builder: (BuildContext context) {
                    final Color accent = report.isEmergency
                        ? Palette.danger
                        : Palette.forCategory(report.category);
                    return Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        CrimeCategories.iconFor(report.category),
                        color: accent,
                        size: 22,
                      ),
                    );
                  }),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          report.category,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          Formatters.relative(report.createdAt),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(status: report.status),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                report.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (report.hasLocation) ...<Widget>[
                const SizedBox(height: 12),
                // Non-interactive thumbnail; IgnorePointer keeps the whole
                // card tappable when the user taps on the map area.
                IgnorePointer(
                  child: MapPreview(
                    latitude: report.latitude!,
                    longitude: report.longitude!,
                    height: 120,
                    zoom: 15,
                  ),
                ),
              ],
              if (report.hasLocation || report.hasMedia) ...<Widget>[
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    if (report.hasLocation) ...<Widget>[
                      Icon(AppIcons.location,
                          size: 15, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          report.locationLabel ??
                              Formatters.coordinates(
                                  report.latitude, report.longitude),
                          style: Theme.of(context).textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    if (report.hasMedia) ...<Widget>[
                      const SizedBox(width: 12),
                      Icon(AppIcons.attachment,
                          size: 15, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        '${report.photoUrls.length + report.videoUrls.length}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
