import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../models/crime_report.dart';
import '../../providers/auth_provider.dart';
import '../../providers/report_provider.dart';
import '../../services/alert_service.dart';
import '../../services/location_service.dart';
import '../../utils/app_icons.dart';
import '../../utils/theme.dart';

/// Emergency SOS screen: press-and-hold to raise an emergency alert with the
/// user's live GPS location.
class SosScreen extends StatefulWidget {
  const SosScreen({super.key});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> {
  bool _sending = false;
  bool _sent = false;
  String? _locationText;

  Future<void> _triggerSos() async {
    setState(() {
      _sending = true;
      _sent = false;
    });

    final ReportProvider reports = context.read<ReportProvider>();
    final AuthProvider auth = context.read<AuthProvider>();
    final LocationResult loc = await reports.fetchLocation();

    final String label = (loc.address ?? '').isNotEmpty
        ? 'SOS · ${loc.address}'
        : 'SOS · live location';

    final CrimeReport? saved = await reports.submit(
      category: 'Medical Emergency',
      description:
          'EMERGENCY SOS raised from the mobile app. Immediate assistance requested.',
      isAnonymous: false,
      isEmergency: true,
      reporterId: auth.user?.uid,
      reporterName: auth.user?.fullName,
      latitude: loc.latitude,
      longitude: loc.longitude,
      locationLabel: label,
    );

    // Relay a real-time push to on-duty officers (best-effort, non-blocking).
    final String who = auth.user?.fullName ?? 'A student';
    final String where = (loc.address ?? '').isNotEmpty
        ? loc.address!
        : (loc.isSuccess
            ? '${loc.latitude!.toStringAsFixed(5)}, ${loc.longitude!.toStringAsFixed(5)}'
            : 'location unavailable');
    unawaited(AlertService().raiseSos(
      body: '$who raised an SOS at $where. Immediate assistance needed.',
      reportId: saved?.id,
      location: where,
    ));

    if (!mounted) return;
    setState(() {
      _sending = false;
      _sent = true;
      if (!loc.isSuccess) {
        _locationText = 'Location unavailable';
      } else if ((loc.address ?? '').isNotEmpty) {
        _locationText =
            '${loc.address}\n${loc.latitude!.toStringAsFixed(5)}, ${loc.longitude!.toStringAsFixed(5)}';
      } else {
        _locationText =
            '${loc.latitude!.toStringAsFixed(5)}, ${loc.longitude!.toStringAsFixed(5)}';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Emergency SOS')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                _sent
                    ? 'Alert sent to the Security Unit'
                    : 'Press and hold the button to alert campus security with your live location.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 40),
              SizedBox(
                height: 260,
                width: 260,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    if (!_sent && !_sending)
                      Container(
                        height: 220,
                        width: 220,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.danger.withValues(alpha: 0.25),
                        ),
                      )
                          .animate(
                              onPlay: (AnimationController c) => c.repeat())
                          .scaleXY(begin: 0.85, end: 1.35, duration: 1500.ms)
                          .fadeOut(duration: 1500.ms),
                    GestureDetector(
                      onLongPress: _sending ? null : _triggerSos,
                      child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 220,
                  width: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (_sent ? Colors.green : AppTheme.danger)
                        .withValues(alpha: 0.15),
                    border: Border.all(
                      color: _sent ? Colors.green : AppTheme.danger,
                      width: 6,
                    ),
                  ),
                  child: Center(
                    child: _sending
                        ? const CircularProgressIndicator()
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                _sent ? AppIcons.check : AppIcons.sos,
                                size: 72,
                                color: _sent ? Colors.green : AppTheme.danger,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _sent ? 'SENT' : 'HOLD',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      _sent ? Colors.green : AppTheme.danger,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                    ),
                  ],
                ),
              )
                  .animate()
                  .scale(
                    begin: const Offset(0.85, 0.85),
                    duration: 450.ms,
                    curve: Curves.easeOutBack,
                  ),
              const SizedBox(height: 40),
              if (_locationText != null)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(AppIcons.location, size: 18),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(_locationText!, textAlign: TextAlign.center),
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
