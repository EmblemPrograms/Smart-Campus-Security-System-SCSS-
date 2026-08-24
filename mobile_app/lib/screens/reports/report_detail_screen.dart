import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../models/crime_report.dart';
import '../../utils/app_icons.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';
import '../../utils/palette.dart';
import '../../widgets/map_preview.dart';
import '../../widgets/status_badge.dart';
import '../media/video_player_screen.dart';

class ReportDetailScreen extends StatelessWidget {
  const ReportDetailScreen({super.key, required this.report});

  final CrimeReport report;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(report.category)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Row(
            children: <Widget>[
              Builder(builder: (BuildContext context) {
                final Color accent = report.isEmergency
                    ? Palette.danger
                    : Palette.forCategory(report.category);
                return Container(
                  height: 52,
                  width: 52,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(CrimeCategories.iconFor(report.category),
                      color: accent),
                );
              }),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(report.category,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    Text(Formatters.dateTime(report.createdAt),
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              StatusBadge(status: report.status),
            ],
          ),
          const SizedBox(height: 20),
          _Section(
            title: 'Description',
            child: Text(report.description),
          ),
          if (report.hasLocation)
            _Section(
              title: 'Location',
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(AppIcons.location, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        if ((report.locationLabel ?? '').isNotEmpty)
                          Text(
                            report.locationLabel!,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        Text(
                          Formatters.coordinates(
                              report.latitude, report.longitude),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (report.hasLocation)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: MapPreview(
                latitude: report.latitude!,
                longitude: report.longitude!,
                height: 200,
                interactive: true,
              ),
            ),
          if (report.isAnonymous)
            _Section(
              title: 'Reporter',
              child: const Row(
                children: <Widget>[
                  Icon(AppIcons.anonymous, size: 18),
                  SizedBox(width: 6),
                  Text('Submitted anonymously'),
                ],
              ),
            ),
          if (report.photoUrls.isNotEmpty)
            _Section(
              title: 'Photo Evidence',
              child: _MediaStrip(paths: report.photoUrls),
            ),
          if (report.videoUrls.isNotEmpty)
            _Section(
              title: 'Video Evidence',
              child: _VideoStrip(urls: report.videoUrls),
            ),
          if (report.aiPredictedCategory != null)
            _Section(
              title: 'AI Classification',
              child: Row(
                children: <Widget>[
                  Icon(AppIcons.aiBrain, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${report.aiPredictedCategory}'
                      '${report.aiConfidence != null ? ' • ${(report.aiConfidence! * 100).toStringAsFixed(0)}% confidence' : ''}',
                    ),
                  ),
                ],
              ),
            ),
          if (report.officerComment != null)
            _Section(
              title: 'Officer Comment',
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(report.officerComment!),
              ),
            ),
        ].animate(interval: 55.ms).fadeIn(duration: 320.ms).slideY(
              begin: 0.12,
              curve: Curves.easeOutCubic,
            ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  letterSpacing: 0.5,
                ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

/// Renders media thumbnails. Local file paths (demo mode) are shown with
/// [Image.file]; remote https URLs with [Image.network].
class _MediaStrip extends StatelessWidget {
  const _MediaStrip({required this.paths});

  final List<String> paths;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: paths.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          final String path = paths[index];
          final bool isRemote = path.startsWith('http');
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: isRemote
                ? Image.network(path,
                    height: 100, width: 100, fit: BoxFit.cover)
                : Image.file(File(path),
                    height: 100,
                    width: 100,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                          height: 100,
                          width: 100,
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          child: const Icon(AppIcons.imagePlaceholder),
                        )),
          );
        },
      ),
    );
  }
}

/// Renders video evidence as tappable poster thumbnails. Cloudinary generates a
/// still poster by swapping the video extension for `.jpg`. Tapping opens the
/// full-screen player.
class _VideoStrip extends StatelessWidget {
  const _VideoStrip({required this.urls});

  final List<String> urls;

  String _poster(String url) {
    final int q = url.indexOf('?');
    final String base = q == -1 ? url : url.substring(0, q);
    final int dot = base.lastIndexOf('.');
    final int slash = base.lastIndexOf('/');
    return dot > slash ? '${base.substring(0, dot)}.jpg' : '$base.jpg';
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: urls.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          final String url = urls[index];
          final bool isRemote = url.startsWith('http');
          return GestureDetector(
            onTap: isRemote
                ? () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => VideoPlayerScreen(url: url),
                      ),
                    )
                : null,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Container(
                    height: 100,
                    width: 140,
                    color: Colors.black,
                    child: isRemote
                        ? Image.network(
                            _poster(url),
                            height: 100,
                            width: 140,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const SizedBox(),
                          )
                        : const SizedBox(),
                  ),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: scheme.surface.withValues(alpha: 0.85),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.play_arrow, color: scheme.primary),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
