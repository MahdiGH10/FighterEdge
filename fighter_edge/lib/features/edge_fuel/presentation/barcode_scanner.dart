import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../../../theme/app_accessibility.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_haptics.dart';
import '../../../theme/app_icons.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/app_typography.dart';
import '../domain/open_food_facts_mapper.dart';

/// How a scan ended.
sealed class ScanOutcome {
  const ScanOutcome();
}

/// A barcode was read. [code] is digits only.
class ScanFound extends ScanOutcome {
  final String code;
  const ScanFound(this.code);
}

/// The athlete closed the scanner without scanning.
class ScanCancelled extends ScanOutcome {
  const ScanCancelled();
}

/// The camera permission was refused (the first time or for good).
class ScanPermissionDenied extends ScanOutcome {
  const ScanPermissionDenied();
}

/// There is no usable camera, or scanning is not supported here.
class ScanUnavailable extends ScanOutcome {
  const ScanUnavailable();
}

/// Reads one barcode with the phone camera.
///
/// An interface so tests can answer with a code, a refusal or a cancel
/// without a camera. The permission is requested only when [scan] opens the
/// camera, which only happens when the athlete taps the scan button.
abstract interface class BarcodeScanner {
  Future<ScanOutcome> scan(BuildContext context);
}

/// The real scanner: a full-screen camera view.
///
/// The camera runs on the phone only. Nothing is recorded; the image is read
/// for a barcode and discarded, and only the digits are used. On Android the
/// reading is done by Google ML Kit, which sends Google technical data about
/// the device, app and scanner performance (never the image); the privacy pages
/// say so.
class CameraBarcodeScanner implements BarcodeScanner {
  const CameraBarcodeScanner();

  @override
  Future<ScanOutcome> scan(BuildContext context) async {
    final outcome = await Navigator.of(context).push<ScanOutcome>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const BarcodeScanScreen(),
      ),
    );
    return outcome ?? const ScanCancelled();
  }
}

class BarcodeScanScreen extends StatefulWidget {
  const BarcodeScanScreen({super.key});

  @override
  State<BarcodeScanScreen> createState() => _BarcodeScanScreenState();
}

class _BarcodeScanScreenState extends State<BarcodeScanScreen> {
  // Product barcodes only: no QR codes or other payloads to act on.
  late final MobileScannerController _controller = MobileScannerController(
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
    ],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _finished = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish(ScanOutcome outcome) {
    if (_finished || !mounted) return;
    _finished = true;
    Navigator.of(context).pop(outcome);
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final code = OpenFoodFactsMapper.normalizeBarcode(barcode.rawValue);
      if (code != null) {
        AppHaptics.commit();
        _finish(ScanFound(code));
        return;
      }
    }
  }

  Widget _error(BuildContext context, MobileScannerException error) {
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    // The sheet that opened the scanner explains what happened; leave the
    // camera view as soon as it is known.
    WidgetsBinding.instance.addPostFrameCallback((_) => _finish(
          denied ? const ScanPermissionDenied() : const ScanUnavailable(),
        ));
    return const ColoredBox(color: AppColors.background);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final frameWidth = (width - Insets.xxxl).clamp(0.0, ScanTokens.frameWidth);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: _error,
          ),
          // The framing window: where to hold the barcode.
          Center(
            child: ExcludeSemantics(
              child: Container(
                width: frameWidth,
                height: ScanTokens.frameHeight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Radii.card),
                  border: Border.all(
                    color: AppColors.primary,
                    width: ScanTokens.frameBorder,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(Insets.sm),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: AppColors.scrim,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    tooltip: l.addFoodScanClose,
                    constraints: const BoxConstraints(
                      minWidth: AppAccessibility.minTouchTarget,
                      minHeight: AppAccessibility.minTouchTarget,
                    ),
                    icon: const Icon(AppIcons.x, color: AppColors.textPrimary),
                    onPressed: () => _finish(const ScanCancelled()),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(Insets.xl),
                child: Semantics(
                  liveRegion: true,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.scrim,
                      borderRadius: BorderRadius.circular(Radii.card),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(Insets.lg),
                      child: Text(
                        l.addFoodScanHint,
                        textAlign: TextAlign.center,
                        style: AppType.callout(color: AppColors.textPrimary),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
