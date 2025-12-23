import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter/services.dart';

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> with WidgetsBindingObserver {
  // Controller to handle scanner actions
  // CONTRÔLEUR DU SCANNER :
  // Cet objet gère la caméra physique.
  // DetectionSpeed.noDuplicates évite de scanner 50 fois le même code en 1 seconde.
  final MobileScannerController controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    returnImage: false,
    formats: const [BarcodeFormat.all],
  );

  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  // Handle lifecycle changes to stop/start camera
  // GESTION DU CYCLE DE VIE (LIFECYCLE) :
  // C'est très important pour éviter que la caméra reste allumée quand on quitte l'appli (batterie).
  // Si l'app est en pause (background) -> On coupe la caméra.
  // Si l'app revient (resumed) -> On rallume la caméra.
  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    super.didChangeAppLifecycleState(state);
    
    if (!controller.value.isInitialized) return;

    switch (state) {
      case AppLifecycleState.resumed:
        try {
          await controller.start();
        } catch (e) {
          debugPrint('QR Debug: Failed to restart camera: $e');
        }
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
         try {
          await controller.stop();
        } catch (e) {
          debugPrint('QR Debug: Failed to stop camera: $e');
        }
        break;
    }
  }

  // LOGIQUE DE DÉTECTION :
  // Cette fonction est appelée plein de fois par seconde quand la caméra voit quelque chose.
  void _handleBarcode(BarcodeCapture capture) {
    if (_isProcessing) return; // Anti-doublon : Si on est déjà en train de traiter un code, on ignore les suivants.

    final List<Barcode> barcodes = capture.barcodes;
    debugPrint('QR Debug: Detected ${barcodes.length} barcodes');
    
    for (final barcode in barcodes) {
      debugPrint('QR Debug: Value: ${barcode.rawValue}');
      if (barcode.rawValue != null) {
        _isProcessing = true;
        // Haptic feedback
        HapticFeedback.mediumImpact();
        
        debugPrint('QR Debug: Popping result: ${barcode.rawValue}');
        
        // Show visual feedback before popping
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Code Detected: ${barcode.rawValue}')),
        );

        // Small delay to let user see feedback
        Future.delayed(const Duration(milliseconds: 500), () {
           if (mounted) {
             Navigator.pop(context, barcode.rawValue);
           }
        });
        break; // Only handle the first code
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: const BoxDecoration(
            color: Colors.black54,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Colors.black54,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: ValueListenableBuilder(
                valueListenable: controller,
                builder: (context, state, child) {
                  if (!state.isInitialized || !state.isRunning) {
                    return const Icon(Icons.flash_off, color: Colors.grey);
                  }
                  return Icon(
                    state.torchState == TorchState.on
                        ? Icons.flash_on
                        : Icons.flash_off,
                    color: Colors.white,
                  );
                },
              ),
              onPressed: () => controller.toggleTorch(),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
             decoration: const BoxDecoration(
              color: Colors.black54,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: ValueListenableBuilder(
                valueListenable: controller,
                builder: (context, state, child) {
                   if (!state.isInitialized || !state.isRunning) {
                    return const Icon(Icons.camera_front, color: Colors.grey);
                  }
                  return Icon(
                    Colors.white == Colors.white // Placeholder for camera switch logic visual
                        ? Icons.cameraswitch_outlined
                        : Icons.cameraswitch, 
                        color: Colors.white
                  );
                },
              ),
               onPressed: () => controller.switchCamera(),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: controller,
            onDetect: _handleBarcode,
            overlayBuilder: (context, constraints) {
               return Container(
                decoration: ShapeDecoration(
                  shape: QrScannerOverlayShape(
                    borderColor: Theme.of(context).primaryColor,
                    borderRadius: 10,
                    borderLength: 30,
                    borderWidth: 10,
                    cutOutSize: 300,
                  ),
                ),
              );
            },
          ),
          Positioned(
            bottom: 80,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Align QR code / Barcode within the frame',
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Custom Shape for Overlay
class QrScannerOverlayShape extends ShapeBorder {
  final Color borderColor;
  final double borderWidth;
  final Color overlayColor;
  final double borderRadius;
  final double borderLength;
  final double cutOutSize;
  final double cutOutBottomOffset;

  const QrScannerOverlayShape({
    this.borderColor = Colors.red,
    this.borderWidth = 10.0,
    this.overlayColor = const Color.fromRGBO(0, 0, 0, 80),
    this.borderRadius = 0,
    this.borderLength = 40,
    this.cutOutSize = 250,
    this.cutOutBottomOffset = 0,
  });

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(getOuterPath(rect), Offset.zero)
      ..addRect(_getCutOutRect(rect));
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    Path _getLeftTopPath(Rect rect) {
      return Path()
        ..moveTo(rect.left, rect.bottom)
        ..lineTo(rect.left, rect.top)
        ..lineTo(rect.right, rect.top);
    }

    return _getLeftTopPath(rect)
      ..lineTo(rect.right, rect.bottom)
      ..lineTo(rect.left, rect.bottom)
      ..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final width = rect.width;
    final borderWidthSize = width / 2;
    final height = rect.height;
    final borderOffset = borderWidth / 2;
    final _mCutOutRect = _getCutOutRect(rect);
    final _mCutOutSize = cutOutSize;

    final backgroundPaint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    final boxPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.fill;

    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(rect),
        Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              _mCutOutRect,
              Radius.circular(borderRadius),
            ),
          ),
      ),
      backgroundPaint,
    );

    // Draw corners
    final path = Path();
    
    // Top left
    path.moveTo(_mCutOutRect.left, _mCutOutRect.top + borderLength);
    path.lineTo(_mCutOutRect.left, _mCutOutRect.top + borderRadius);
    path.quadraticBezierTo(_mCutOutRect.left, _mCutOutRect.top, _mCutOutRect.left + borderRadius, _mCutOutRect.top);
    path.lineTo(_mCutOutRect.left + borderLength, _mCutOutRect.top);

    // Top right
    path.moveTo(_mCutOutRect.right - borderLength, _mCutOutRect.top);
    path.lineTo(_mCutOutRect.right - borderRadius, _mCutOutRect.top);
    path.quadraticBezierTo(_mCutOutRect.right, _mCutOutRect.top, _mCutOutRect.right, _mCutOutRect.top + borderRadius);
    path.lineTo(_mCutOutRect.right, _mCutOutRect.top + borderLength);

    // Bottom right
    path.moveTo(_mCutOutRect.right, _mCutOutRect.bottom - borderLength);
    path.lineTo(_mCutOutRect.right, _mCutOutRect.bottom - borderRadius);
    path.quadraticBezierTo(_mCutOutRect.right, _mCutOutRect.bottom, _mCutOutRect.right - borderRadius, _mCutOutRect.bottom);
    path.lineTo(_mCutOutRect.right - borderLength, _mCutOutRect.bottom);

    // Bottom left
    path.moveTo(_mCutOutRect.left + borderLength, _mCutOutRect.bottom);
    path.lineTo(_mCutOutRect.left + borderRadius, _mCutOutRect.bottom);
    path.quadraticBezierTo(_mCutOutRect.left, _mCutOutRect.bottom, _mCutOutRect.left, _mCutOutRect.bottom - borderRadius);
    path.lineTo(_mCutOutRect.left, _mCutOutRect.bottom - borderLength);

    canvas.drawPath(path, borderPaint);
  }

  Rect _getCutOutRect(Rect rect) {
    return Rect.fromCenter(
      center: rect.center.translate(0, -cutOutBottomOffset),
      width: cutOutSize,
      height: cutOutSize,
    );
  }

  @override
  ShapeBorder scale(double t) {
    return QrScannerOverlayShape(
      borderColor: borderColor,
      borderWidth: borderWidth * t,
      overlayColor: overlayColor,
      borderRadius: borderRadius * t,
      borderLength: borderLength * t,
      cutOutSize: cutOutSize * t,
      cutOutBottomOffset: cutOutBottomOffset * t,
    );
  }
}
