import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/detection.dart';
import '../../domain/repositories/waste_detector.dart';
import '../navigation/routes.dart';
import '../viewmodels/capture_view_model.dart';
import '../widgets/organisms/capture_sheet.dart';
import '../widgets/organisms/detection_overlay.dart';

/// Cámara con detección en vivo y revisión de la foto tomada.
class CaptureView extends StatefulWidget {
  const CaptureView({super.key});

  @override
  State<CaptureView> createState() => _CaptureViewState();
}

class _CaptureViewState extends State<CaptureView> with WidgetsBindingObserver {
  static const _dark = Color(0xFF0B1220);

  CameraController? _camera;
  String? _cameraError;
  bool _torch = false;
  bool _isShooting = false;
  bool _isOpening = false;

  CaptureViewModel get _model => context.read<CaptureViewModel>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Los permisos se piden uno tras otro: primero cámara, luego ubicación.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _openCamera();
      if (mounted) await _model.start();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_camera?.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      unawaited(_closeCamera());
    } else if (state == AppLifecycleState.resumed && !_model.hasPhoto) {
      unawaited(_openCamera());
    }
  }

  Future<void> _openCamera() async {
    if (_isOpening || _camera != null) return;
    _isOpening = true;
    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('none', null);
      final description = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      controller = CameraController(
        description,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      await controller.startImageStream(
        (image) => _onFrame(image, description.sensorOrientation),
      );
      setState(() {
        _camera = controller;
        _cameraError = null;
        _torch = false;
      });
    } on CameraException catch (error) {
      await controller?.dispose();
      if (!mounted) return;
      setState(
        () => _cameraError = error.code.startsWith('CameraAccess')
            ? 'Permite el uso de la cámara desde los ajustes, o elige una foto de la galería.'
            : 'La cámara no está disponible. Puedes elegir una foto de la galería.',
      );
    } finally {
      _isOpening = false;
    }
  }

  Future<void> _closeCamera() async {
    final camera = _camera;
    if (camera == null) return;
    setState(() => _camera = null);
    await camera.dispose();
  }

  void _onFrame(CameraImage image, int rotation) {
    if (!mounted || image.planes.length < 3) return;
    final [y, u, v, ...] = image.planes;
    unawaited(
      _model.analyzeFrame(
        CameraFrame(
          width: image.width,
          height: image.height,
          y: Uint8List.fromList(y.bytes),
          u: Uint8List.fromList(u.bytes),
          v: Uint8List.fromList(v.bytes),
          yRowStride: y.bytesPerRow,
          uvRowStride: u.bytesPerRow,
          uvPixelStride: u.bytesPerPixel ?? 1,
          rotationDegrees: rotation,
        ),
      ),
    );
  }

  Future<void> _shoot() async {
    final camera = _camera;
    if (camera == null || _isShooting) return;
    setState(() => _isShooting = true);
    try {
      await camera.stopImageStream();
      final photo = await camera.takePicture();
      unawaited(HapticFeedback.mediumImpact());
      if (!mounted) return;
      unawaited(_model.analyzePhoto(photo.path));
      await _closeCamera();
    } on CameraException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo tomar la foto.')),
      );
      await _closeCamera();
      await _openCamera();
    } finally {
      if (mounted) setState(() => _isShooting = false);
    }
  }

  Future<void> _pick() async {
    try {
      final photo = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (photo == null || !mounted) return;
      unawaited(_model.analyzePhoto(photo.path));
      await _closeCamera();
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir la galería.')),
      );
    }
  }

  Future<void> _toggleTorch() async {
    final camera = _camera;
    if (camera == null) return;
    try {
      await camera.setFlashMode(_torch ? FlashMode.off : FlashMode.torch);
      if (mounted) setState(() => _torch = !_torch);
    } on CameraException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Esta cámara no tiene linterna.')),
      );
    }
  }

  void _retake() {
    _model.discard();
    unawaited(_openCamera());
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CaptureViewModel>();
    final hasPhoto = model.hasPhoto;
    return PopScope(
      canPop: !model.hasPhoto,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _retake();
      },
      child: AnnotatedRegion(
        value: hasPhoto
            ? AppTheme.overlayOnDark.copyWith(
                systemNavigationBarIconBrightness: Brightness.dark,
              )
            : AppTheme.overlayOnDark,
        child: Scaffold(
          backgroundColor: _dark,
          body: Column(
            children: [
              SafeArea(bottom: false, child: _header(model)),
              if (hasPhoto)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                  child: _GpsPill(model),
                ),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _image(model),
                    if (!hasPhoto)
                      Positioned(
                        left: 14,
                        top: 14,
                        right: 14,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: _GpsPill(model),
                        ),
                      ),
                    if (!hasPhoto)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_camera != null) _CloserHint(model),
                            _controls(),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (model.hasPhoto)
                CaptureSheet(
                  onRetake: _retake,
                  onContinue: () =>
                      context.push(Routes.confirm, extra: model.draft),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(CaptureViewModel model) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Volver',
            onPressed: () => Navigator.maybePop(context),
            color: Colors.white,
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  'Detección IA',
                  style: text.titleSmall?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 3),
                Text(
                  model.hasPhoto
                      ? 'Paso 2 de 3 · Revisar'
                      : 'Paso 1 de 3 · En vivo',
                  style: text.labelSmall?.copyWith(
                    color: const Color(0xFF86EFAC),
                  ),
                ),
              ],
            ),
          ),
          // En la revisión la linterna no actúa: solo se guarda su lugar.
          if (model.hasPhoto)
            const SizedBox(width: 48)
          else
            IconButton(
              tooltip: _torch ? 'Apagar linterna' : 'Encender linterna',
              onPressed: _camera == null ? null : _toggleTorch,
              color: _torch ? const Color(0xFFFACC15) : Colors.white,
              disabledColor: Colors.white24,
              icon: Icon(_torch ? LucideIcons.zap : LucideIcons.zapOff),
            ),
        ],
      ),
    );
  }

  Widget _image(CaptureViewModel model) {
    final photo = model.photoPath;
    if (photo != null) {
      return Center(
        child: !model.showsDetections
            ? Image.file(File(photo), fit: BoxFit.contain)
            : AspectRatio(
                aspectRatio: model.result.aspectRatio,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(File(photo), fit: BoxFit.fill),
                    DetectionOverlay(detections: model.result.detections),
                  ],
                ),
              ),
      );
    }
    final camera = _camera;
    if (camera == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: _cameraError == null
              ? const CircularProgressIndicator(color: Colors.white)
              : Text(
                  _cameraError!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: Colors.white),
                ),
        ),
      );
    }
    return _LivePreview(camera: camera, detections: model.result.detections);
  }

  Widget _controls() => Container(
    padding: const EdgeInsets.fromLTRB(28, 40, 28, 28),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x000B1220), Color(0xDD0B1220)],
      ),
    ),
    child: SafeArea(
      top: false,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton.filled(
            key: const Key('galeria'),
            tooltip: 'Elegir de la galería',
            onPressed: _pick,
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xA60F172A),
              side: const BorderSide(color: Colors.white54),
              foregroundColor: Colors.white,
              minimumSize: const Size.square(52),
            ),
            icon: const Icon(LucideIcons.images, size: 22),
          ),
          Semantics(
            button: true,
            label: 'Tomar foto',
            child: GestureDetector(
              onTap: _camera == null || _isShooting ? null : _shoot,
              child: Container(
                width: 76,
                height: 76,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3.5),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _camera == null || _isShooting
                        ? Colors.white38
                        : Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox.square(dimension: 52),
        ],
      ),
    ),
  );
}

/// Vista de cámara que llena el espacio, con las cajas en la misma escala.
class _LivePreview extends StatelessWidget {
  const _LivePreview({required this.camera, required this.detections});

  final CameraController camera;
  final List<Detection> detections;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final area = constraints.biggest;
      // La cámara informa su proporción en horizontal.
      final ratio = 1 / camera.value.aspectRatio;
      final fitted = area.width / area.height > ratio
          ? Size(area.width, area.width / ratio)
          : Size(area.height * ratio, area.height);
      return ClipRect(
        child: OverflowBox(
          maxWidth: fitted.width,
          maxHeight: fitted.height,
          child: SizedBox.fromSize(
            size: fitted,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CameraPreview(camera),
                DetectionOverlay(
                  detections: detections,
                  crop: EdgeInsets.symmetric(
                    horizontal: (fitted.width - area.width) / 2,
                    vertical: (fitted.height - area.height) / 2,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Consejo sobre la cámara cuando el residuo se ve pequeño.
class _CloserHint extends StatelessWidget {
  const _CloserHint(this.model);

  final CaptureViewModel model;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 250),
    child: !model.shouldMoveCloser
        ? const SizedBox.shrink()
        : Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xD90B1220),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    LucideIcons.zoomIn,
                    size: 16,
                    color: Color(0xFF86EFAC),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Acércate al residuo',
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
  );
}

class _GpsPill extends StatelessWidget {
  const _GpsPill(this.model);

  final CaptureViewModel model;

  @override
  Widget build(BuildContext context) {
    final location = model.location;
    final (color, label) = switch ((location, model.locationError)) {
      (final location?, _) => (
        const Color(0xFF4ADE80),
        'GPS activo · ${location.formatted} (±${location.accuracy.round()} m)',
      ),
      (_, final _?) => (const Color(0xFFFBBF24), 'Sin ubicación. Reintentar'),
      _ => (Colors.white, 'Buscando ubicación…'),
    };
    return Material(
      color: const Color(0xB30B1220),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: model.locationError == null ? null : model.locate,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.mapPin, size: 14, color: color),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
