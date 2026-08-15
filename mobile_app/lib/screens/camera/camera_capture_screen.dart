import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../utils/app_icons.dart';

/// Full-screen in-app camera. Captures a photo **inside the app** (rather than
/// launching the external camera app), so Android does not evict the app on
/// low-memory devices. Returns the captured [File] via [Navigator.pop], or null
/// if cancelled.
class CameraCaptureScreen extends StatefulWidget {
  const CameraCaptureScreen({super.key});

  /// Convenience: push the camera and await the captured file.
  static Future<File?> capture(BuildContext context) {
    return Navigator.of(context).push<File>(
      MaterialPageRoute<File>(builder: (_) => const CameraCaptureScreen()),
    );
  }

  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen>
    with WidgetsBindingObserver {
  List<CameraDescription> _cameras = <CameraDescription>[];
  CameraController? _controller;
  int _cameraIndex = 0;
  bool _initializing = true;
  bool _capturing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setup();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraController? c = _controller;
    if (c == null || _cameras.isEmpty) return;
    if (state == AppLifecycleState.inactive) {
      if (mounted) setState(() => _initializing = true);
      c.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initController(_cameras[_cameraIndex]);
    }
  }

  Future<void> _setup() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() {
          _initializing = false;
          _error = 'No camera found on this device.';
        });
        return;
      }
      // Prefer the back camera.
      _cameraIndex = _cameras.indexWhere(
        (CameraDescription c) => c.lensDirection == CameraLensDirection.back,
      );
      if (_cameraIndex < 0) _cameraIndex = 0;
      await _initController(_cameras[_cameraIndex]);
    } on CameraException catch (e) {
      setState(() {
        _initializing = false;
        _error = e.code == 'CameraAccessDenied'
            ? 'Camera permission denied. Enable it in Settings.'
            : 'Could not open the camera.';
      });
    }
  }

  Future<void> _initController(CameraDescription description) async {
    final CameraController controller = CameraController(
      description,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    _controller = controller;
    try {
      await controller.initialize();
    } on CameraException catch (_) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _error = 'Could not start the camera.';
      });
      return;
    }
    if (!mounted) return;
    setState(() => _initializing = false);
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    setState(() => _initializing = true);
    await _controller?.dispose();
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _initController(_cameras[_cameraIndex]);
  }

  Future<void> _capture() async {
    final CameraController? c = _controller;
    if (c == null || !c.value.isInitialized || _capturing) return;
    setState(() => _capturing = true);
    try {
      final XFile shot = await c.takePicture();
      if (!mounted) return;
      Navigator.of(context).pop(File(shot.path));
    } on CameraException catch (_) {
      if (!mounted) return;
      setState(() => _capturing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to capture photo. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _error != null
            ? _ErrorView(message: _error!, onClose: () => Navigator.pop(context))
            : _initializing || _controller == null
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  )
                : _CameraView(
                    controller: _controller!,
                    capturing: _capturing,
                    canSwitch: _cameras.length > 1,
                    onCapture: _capture,
                    onSwitch: _switchCamera,
                    onClose: () => Navigator.pop(context),
                  ),
      ),
    );
  }
}

class _CameraView extends StatelessWidget {
  const _CameraView({
    required this.controller,
    required this.capturing,
    required this.canSwitch,
    required this.onCapture,
    required this.onSwitch,
    required this.onClose,
  });

  final CameraController controller;
  final bool capturing;
  final bool canSwitch;
  final VoidCallback onCapture;
  final VoidCallback onSwitch;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Center(child: CameraPreview(controller)),
        // Close button
        Positioned(
          top: 8,
          left: 8,
          child: IconButton(
            icon: const Icon(Icons.close, color: Colors.white, size: 28),
            onPressed: onClose,
          ),
        ),
        // Bottom controls
        Positioned(
          bottom: 32,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const SizedBox(width: 64),
              const Spacer(),
              GestureDetector(
                onTap: onCapture,
                child: Container(
                  height: 76,
                  width: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white24,
                    border: Border.all(color: Colors.white, width: 4),
                  ),
                  child: capturing
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 3,
                          ),
                        )
                      : const Icon(Icons.circle, color: Colors.white, size: 56),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 64,
                child: canSwitch
                    ? IconButton(
                        icon: const Icon(Icons.cameraswitch_outlined,
                            color: Colors.white, size: 30),
                        onPressed: onSwitch,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onClose});

  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(AppIcons.camera, color: Colors.white54, size: 56),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: onClose, child: const Text('Close')),
          ],
        ),
      ),
    );
  }
}
