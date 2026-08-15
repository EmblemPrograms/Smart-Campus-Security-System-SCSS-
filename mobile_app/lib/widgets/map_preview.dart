import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../utils/app_icons.dart';

/// A map preview with a single pin, rendered from free tiles (no API key).
///
/// * Street tiles: OpenStreetMap.
/// * Satellite tiles: Esri World Imagery.
///
/// Set [interactive] to false for embedding inside a scrolling form/list so the
/// map does not capture drag gestures. When [interactive] is true a Street /
/// Satellite toggle is shown.
class MapPreview extends StatefulWidget {
  const MapPreview({
    super.key,
    required this.latitude,
    required this.longitude,
    this.label,
    this.height = 180,
    this.zoom = 16,
    this.interactive = false,
    bool? showLayerToggle,
  }) : showLayerToggle = showLayerToggle ?? interactive;

  final double latitude;
  final double longitude;
  final String? label;
  final double height;
  final double zoom;
  final bool interactive;
  final bool showLayerToggle;

  @override
  State<MapPreview> createState() => _MapPreviewState();
}

class _MapPreviewState extends State<MapPreview> {
  static const String _osmUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String _esriUrl =
      'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';

  bool _satellite = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final LatLng point = LatLng(widget.latitude, widget.longitude);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          children: <Widget>[
            FlutterMap(
              options: MapOptions(
                initialCenter: point,
                initialZoom: widget.zoom,
                interactionOptions: InteractionOptions(
                  flags: widget.interactive
                      ? InteractiveFlag.all
                      : InteractiveFlag.none,
                ),
              ),
              children: <Widget>[
                TileLayer(
                  urlTemplate: _satellite ? _esriUrl : _osmUrl,
                  userAgentPackageName: 'ng.edu.fedpolyede.scss',
                  maxZoom: 19,
                ),
                MarkerLayer(
                  markers: <Marker>[
                    Marker(
                      point: point,
                      width: 44,
                      height: 44,
                      alignment: Alignment.topCenter,
                      child: Icon(
                        AppIcons.locationPin,
                        color: scheme.error,
                        size: 44,
                        shadows: const <Shadow>[
                          Shadow(blurRadius: 4, color: Colors.black45),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                color: Colors.white70,
                child: Text(
                  _satellite ? '© Esri' : '© OpenStreetMap',
                  style: const TextStyle(fontSize: 9, color: Colors.black87),
                ),
              ),
            ),
            if (widget.label != null && widget.label!.isNotEmpty)
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: scheme.surface.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(AppIcons.location, size: 14, color: scheme.error),
                      const SizedBox(width: 4),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 200),
                        child: Text(
                          widget.label!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (widget.showLayerToggle)
              Positioned(
                right: 8,
                top: 8,
                child: Material(
                  color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => setState(() => _satellite = !_satellite),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(_satellite ? Icons.map_outlined : Icons.satellite_alt_outlined,
                              size: 16, color: scheme.primary),
                          const SizedBox(width: 5),
                          Text(
                            _satellite ? 'Street' : 'Satellite',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
