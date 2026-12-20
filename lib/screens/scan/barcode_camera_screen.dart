import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart' as ms;

import '../../services/permission_service.dart';
import '../../theme.dart';
import '../../widgets/permission_help.dart';

/// Quét barcode/QR trực tiếp bằng camera, trả về mã đọc được.
class BarcodeCameraScreen extends StatefulWidget {
  const BarcodeCameraScreen({super.key});

  @override
  State<BarcodeCameraScreen> createState() => _BarcodeCameraScreenState();
}

class _BarcodeCameraScreenState extends State<BarcodeCameraScreen> {
  final _controller = ms.MobileScannerController(
    autoStart: false,
    detectionSpeed: ms.DetectionSpeed.noDuplicates,
  );
  bool? _granted;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final ok = await PermissionService.camera();
    if (!mounted) return;
    setState(() => _granted = ok);
    if (ok) await _controller.start();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(ms.BarcodeCapture capture) {
    if (_done) return;
    for (final b in capture.barcodes) {
      final v = (b.rawValue ?? b.displayValue ?? '').trim();
      if (v.isNotEmpty) {
        _done = true;
        Navigator.pop(context, v);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Quét barcode / QR'),
        actions: [
          if (_granted == true)
            IconButton(
              tooltip: 'Đèn flash',
              icon: const Icon(Icons.flashlight_on_outlined),
              onPressed: _controller.toggleTorch,
            ),
        ],
      ),
      body: switch (_granted) {
        null => const Center(child: CircularProgressIndicator()),
        false => PermissionHelp(
            title: 'Cần quyền camera để quét mã',
            message:
                'Bạn đã từ chối quyền camera. Hãy mở Cài đặt > Quyền > Camera '
                'và chọn "Cho phép khi dùng ứng dụng", hoặc quay lại để gõ mã '
                'bằng tay.',
            onRetry: _init,
          ),
        true => Stack(
            children: [
              ms.MobileScanner(
                controller: _controller,
                onDetect: _onDetect,
                errorBuilder: (context, error) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('Không mở được camera: ${error.errorCode.name}',
                        textAlign: TextAlign.center),
                  ),
                ),
              ),
              Center(
                child: Container(
                  width: 260,
                  height: 180,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.accent, width: 3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              const Positioned(
                left: 24,
                right: 24,
                bottom: 48,
                child: Text(
                  'Đưa barcode hoặc mã QR vào khung',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
            ],
          ),
      },
    );
  }
}
