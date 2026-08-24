import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/report_provider.dart';
import '../../services/ai_service.dart';
import '../../services/location_service.dart';
import '../../services/media_service.dart';
import '../../utils/app_icons.dart';
import '../../utils/constants.dart';
import '../camera/camera_capture_screen.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/map_preview.dart';

class ReportCrimeScreen extends StatefulWidget {
  const ReportCrimeScreen({super.key, this.anonymous = false});

  /// When true the form opens pre-set to anonymous reporting.
  final bool anonymous;

  @override
  State<ReportCrimeScreen> createState() => _ReportCrimeScreenState();
}

class _ReportCrimeScreenState extends State<ReportCrimeScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _description = TextEditingController();
  final MediaService _media = MediaService();

  String _category = CrimeCategories.all.first;
  late bool _anonymous;
  DateTime _dateTime = DateTime.now();

  bool _fetchingLocation = false;
  double? _lat;
  double? _lng;
  String? _address;
  String? _locationError;

  final List<File> _photos = <File>[];
  final List<File> _videos = <File>[];

  bool _classifying = false;
  String? _aiCategory;
  double? _aiConfidence;
  AiSource? _aiSource;

  @override
  void initState() {
    super.initState();
    _anonymous = widget.anonymous;
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchLocation());
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _fetchLocation() async {
    setState(() {
      _fetchingLocation = true;
      _locationError = null;
    });
    final LocationResult res =
        await context.read<ReportProvider>().fetchLocation();
    if (!mounted) return;
    setState(() {
      _fetchingLocation = false;
      if (res.isSuccess) {
        _lat = res.latitude;
        _lng = res.longitude;
        _address = res.address;
      } else {
        _locationError = res.error;
      }
    });
  }

  Future<void> _addPhoto() async {
    final File? file = await CameraCaptureScreen.capture(context);
    if (file != null && mounted) setState(() => _photos.add(file));
  }

  Future<void> _addPhotoFromGallery() async {
    final List<File> files = await _media.pickImages();
    if (files.isNotEmpty) setState(() => _photos.addAll(files));
  }

  Future<void> _addVideo() async {
    final File? file = await _media.pickVideo(fromCamera: true);
    if (file != null) setState(() => _videos.add(file));
  }

  Future<void> _pickDateTime() async {
    final DateTime now = DateTime.now();
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
    );
    if (!mounted) return;
    setState(() {
      _dateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _dateTime.hour,
        time?.minute ?? _dateTime.minute,
      );
    });
  }

  Future<void> _suggestCategory() async {
    if (_description.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Type a description first, then let AI suggest a category.')),
      );
      return;
    }
    setState(() => _classifying = true);
    final AiClassification result =
        await context.read<ReportProvider>().classify(_description.text);
    if (!mounted) return;
    setState(() {
      _classifying = false;
      _aiCategory = result.category;
      _aiConfidence = result.confidence;
      _aiSource = result.source;
      if (CrimeCategories.all.contains(result.category)) {
        _category = result.category;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final AuthProvider auth = context.read<AuthProvider>();
    final ReportProvider reports = context.read<ReportProvider>();

    // Ensure every report carries AI metadata, classifying now if the user
    // never pressed the suggest button.
    String? aiCategory = _aiCategory;
    double? aiConfidence = _aiConfidence;
    if (aiCategory == null) {
      final AiClassification result = await reports.classify(_description.text);
      aiCategory = result.category;
      aiConfidence = result.confidence;
    }

    final report = await reports.submit(
      category: _category,
      description: _description.text,
      isAnonymous: _anonymous,
      reporterId: auth.user?.uid,
      reporterName: auth.user?.fullName,
      latitude: _lat,
      longitude: _lng,
      locationLabel: _address,
      aiPredictedCategory: aiCategory,
      aiConfidence: aiConfidence,
      photos: _photos,
      videos: _videos,
    );

    if (!mounted) return;
    if (report != null) {
      showDialog<void>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          icon: const Icon(AppIcons.success, color: Colors.green, size: 48),
          title: const Text('Report Submitted'),
          content: const Text(
            'Your report has been received by the Security Unit. '
            'You can track its status under "My Reports".',
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(reports.error ?? 'Submission failed')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ReportProvider reports = context.watch<ReportProvider>();
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_anonymous ? 'Anonymous Report' : 'Report an Incident'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _label('Crime Category'),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(AppIcons.category),
                  ),
                  items: CrimeCategories.all
                      .map((String c) => DropdownMenuItem<String>(
                            value: c,
                            child: Row(
                              children: <Widget>[
                                Icon(CrimeCategories.iconFor(c), size: 18),
                                const SizedBox(width: 10),
                                Text(c),
                              ],
                            ),
                          ))
                      .toList(),
                  onChanged: (String? v) =>
                      setState(() => _category = v ?? _category),
                ),
                const SizedBox(height: 16),
                _label('Description'),
                TextFormField(
                  controller: _description,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Describe what happened, who was involved, and any other details…',
                    alignLabelWithHint: true,
                  ),
                  validator: (String? v) =>
                      Validators.required(v, field: 'Description'),
                ),
                const SizedBox(height: 10),
                _AiSuggestRow(
                  classifying: _classifying,
                  aiCategory: _aiCategory,
                  aiConfidence: _aiConfidence,
                  aiSource: _aiSource,
                  onSuggest: _classifying ? null : _suggestCategory,
                ),
                const SizedBox(height: 16),
                _label('Location (automatic)'),
                _LocationTile(
                  fetching: _fetchingLocation,
                  lat: _lat,
                  lng: _lng,
                  address: _address,
                  error: _locationError,
                  onRetry: _fetchLocation,
                ),
                if (_lat != null && _lng != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: MapPreview(
                      latitude: _lat!,
                      longitude: _lng!,
                      label: _address,
                    ),
                  ),
                const SizedBox(height: 16),
                _label('Date & Time'),
                Card(
                  child: ListTile(
                    leading: const Icon(AppIcons.calendar),
                    title: Text(Formatters.dateTime(_dateTime)),
                    trailing: const Icon(AppIcons.edit, size: 18),
                    onTap: _pickDateTime,
                  ),
                ),
                const SizedBox(height: 16),
                _label('Photo & Video Evidence'),
                _MediaPickerRow(
                  photoCount: _photos.length,
                  videoCount: _videos.length,
                  onCamera: _addPhoto,
                  onGallery: _addPhotoFromGallery,
                  onVideo: _addVideo,
                ),
                if (_photos.isNotEmpty || _videos.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      '${_photos.length} photo(s), ${_videos.length} video(s) attached',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _anonymous,
                  onChanged: (bool v) => setState(() => _anonymous = v),
                  title: const Text('Report anonymously'),
                  subtitle: Text(
                    'Your name will not be attached to this report.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: reports.isSubmitting ? null : _submit,
                  icon: reports.isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(AppIcons.send),
                  label: Text(
                      reports.isSubmitting ? 'Submitting…' : 'Submit Report'),
                ),
                const SizedBox(height: 8),
              ]
                  .animate(interval: 45.ms)
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.08, curve: Curves.easeOutCubic),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
      );
}

class _LocationTile extends StatelessWidget {
  const _LocationTile({
    required this.fetching,
    required this.lat,
    required this.lng,
    required this.address,
    required this.error,
    required this.onRetry,
  });

  final bool fetching;
  final double? lat;
  final double? lng;
  final String? address;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    Widget content;
    if (fetching) {
      content = const ListTile(
        leading: SizedBox(
          height: 22,
          width: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        title: Text('Getting your location…'),
      );
    } else if (lat != null && lng != null) {
      final bool hasAddress = (address ?? '').isNotEmpty;
      content = ListTile(
        leading: Icon(AppIcons.locationPin, color: scheme.primary),
        title: Text(
          hasAddress ? address! : 'GPS location captured',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(Formatters.coordinates(lat, lng)),
        trailing: IconButton(
          icon: const Icon(AppIcons.refresh),
          tooltip: 'Refresh location',
          onPressed: onRetry,
        ),
        isThreeLine: false,
      );
    } else {
      content = ListTile(
        leading: Icon(AppIcons.locationOff, color: scheme.error),
        title: Text(error ?? 'Location unavailable'),
        trailing: TextButton(onPressed: onRetry, child: const Text('Retry')),
      );
    }
    return Card(child: content);
  }
}

class _MediaPickerRow extends StatelessWidget {
  const _MediaPickerRow({
    required this.photoCount,
    required this.videoCount,
    required this.onCamera,
    required this.onGallery,
    required this.onVideo,
  });

  final int photoCount;
  final int videoCount;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onVideo;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _PickerButton(
            icon: AppIcons.camera,
            label: 'Camera',
            onTap: onCamera,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PickerButton(
            icon: AppIcons.gallery,
            label: 'Gallery',
            onTap: onGallery,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PickerButton(
            icon: AppIcons.video,
            label: 'Video',
            onTap: onVideo,
          ),
        ),
      ],
    );
  }
}

/// "Suggest category with AI" control + the resulting prediction chip.
class _AiSuggestRow extends StatelessWidget {
  const _AiSuggestRow({
    required this.classifying,
    required this.aiCategory,
    required this.aiConfidence,
    required this.aiSource,
    required this.onSuggest,
  });

  final bool classifying;
  final String? aiCategory;
  final double? aiConfidence;
  final AiSource? aiSource;
  final VoidCallback? onSuggest;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        OutlinedButton.icon(
          onPressed: onSuggest,
          icon: classifying
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(AppIcons.aiSparkle, size: 18),
          label: Text(classifying ? 'Analysing…' : 'Suggest category with AI'),
        ),
        if (aiCategory != null && !classifying)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: <Widget>[
                  Icon(AppIcons.aiBrain, size: 18, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: <TextSpan>[
                          TextSpan(
                            text: 'AI suggests: ',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          TextSpan(
                            text: aiCategory,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(
                            text:
                                '  ·  ${((aiConfidence ?? 0) * 100).toStringAsFixed(0)}% confidence'
                                '${aiSource == AiSource.onDevice ? ' (on-device)' : ''}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
      child: Column(
        children: <Widget>[
          Icon(icon),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
