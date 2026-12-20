import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/scan_options.dart';
import '../../services/import_service.dart';
import '../../services/permission_service.dart';
import '../../services/scanner_service.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/permission_help.dart';
import 'review_screen.dart';
import 'scan_flow.dart';

/// Màn hình quét: chọn chế độ, khổ giấy, đầu ra rồi mở camera quét.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key, this.initialOutput = ScanOutput.quet});
  final ScanOutput initialOutput;

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  ScanMode _mode = ScanMode.don;
  PaperSize _paper = PaperSize.autoA4;
  late ScanOutput _output = widget.initialOutput;
  bool _splitByBarcode = true;
  bool _busy = false;

  Future<void> _scan() async {
    if (_busy) return;
    final granted = await PermissionService.camera();
    if (!mounted) return;
    if (!granted) {
      final wantImport = await showCameraDeniedDialog(context);
      if (wantImport) await _importImages();
      return;
    }
    setState(() => _busy = true);
    try {
      final images = await ScannerService.scan(pageLimit: 100);
      if (!mounted || images.isEmpty) return;
      await _review(images);
    } catch (e) {
      if (mounted) {
        showSnack(context,
            'Không mở được trình quét: $e. Máy cần Google Play Services; bạn vẫn có thể dùng Nhập ảnh.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _review(List<String> images) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReviewScreen(
          images: images,
          paper: _paper,
          output: _output,
          mode: _mode,
          splitByBarcode: _mode == ScanMode.hangLoat && _splitByBarcode,
        ),
      ),
    );
  }

  Future<void> _importImages() async {
    final s = await readSettings(ref);
    final images = await ImportService.pickImages(s.quality);
    if (!mounted || images.isEmpty) return;
    await _review(images);
  }

  Future<void> _importFiles() async {
    final picked = await ImportService.pickFiles();
    if (!mounted || picked.isEmpty) return;
    if (picked.pdfs.isNotEmpty) {
      final docs =
          await importPdfFiles(context, ref, picked.pdfs, output: _output);
      if (!mounted) return;
      if (picked.images.isEmpty) {
        openSavedDocuments(context, docs,
            showText: _output != ScanOutput.quet);
        return;
      }
      showSnack(context, 'Đã nhập ${docs.length} file PDF');
    }
    if (picked.images.isNotEmpty) await _review(picked.images);
  }

  void _help() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hướng dẫn'),
        content: const Text(
          '• Đơn: các trang chụp liên tiếp thành 1 tài liệu.\n'
          '• Hàng loạt: chụp nhiều giấy tờ một lần. Mỗi khi gặp barcode mới, '
          'app bắt đầu một tài liệu mới đặt tên theo mã đó.\n'
          '• Trình quét tự bắt 4 mép giấy, cho chỉnh góc, lọc ảnh, chụp lại.\n'
          '• Trích xuất văn bản: nhận dạng chữ để copy và tìm kiếm.\n'
          '• Thành Word: nhận dạng chữ rồi xuất file .docx.\n'
          '• Mọi xử lý chạy trên máy, không gửi ảnh lên server.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Đã hiểu')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    iconSize: 30,
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                  const Spacer(),
                  IconButton(
                    iconSize: 30,
                    tooltip: 'Hướng dẫn',
                    onPressed: _help,
                    icon: const Icon(Icons.help_outline),
                  ),
                ],
              ),
            ),
            Expanded(child: _preview()),
            const SizedBox(height: 12),
            _optionsRow(),
            const SizedBox(height: 12),
            _outputTabs(),
            const SizedBox(height: 12),
            _bottomBar(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _preview() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.outline),
      ),
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.accent, width: 3),
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.4),
                          blurRadius: 40),
                    ],
                  ),
                  child: const Icon(Icons.document_scanner_rounded,
                      size: 72, color: Colors.white),
                ),
                const SizedBox(height: 20),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    'Bấm nút chụp để mở camera. App tự bắt 4 mép giấy.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: AppColors.textMuted),
                  ),
                ),
                if (_mode == ScanMode.hangLoat) ...[
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: SwitchListTile(
                      value: _splitByBarcode,
                      onChanged: (v) => setState(() => _splitByBarcode = v),
                      title: const Text('Tách tài liệu theo barcode'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 20,
            child: Center(child: _modeToggle()),
          ),
        ],
      ),
    );
  }

  Widget _modeToggle() {
    return SegmentedButton<ScanMode>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(120, 52),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
      segments: const [
        ButtonSegment(value: ScanMode.don, label: Text('Đơn')),
        ButtonSegment(value: ScanMode.hangLoat, label: Text('Hàng loạt')),
      ],
      selected: {_mode},
      onSelectionChanged: (s) => setState(() => _mode = s.first),
    );
  }

  Widget _optionsRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PopupMenuButton<PaperSize>(
            initialValue: _paper,
            onSelected: (p) => setState(() => _paper = p),
            itemBuilder: (_) => [
              for (final p in PaperSize.values)
                PopupMenuItem(value: p, child: Text(p.label)),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.outline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Khổ: ${_paper.label}',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 6),
                  const Icon(Icons.expand_more),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _outputTabs() {
    Widget tab(ScanOutput o, String label) {
      final selected = _output == o;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _output = o),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.accent : Colors.white70,
                  ),
                ),
                const SizedBox(height: 6),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 3,
                  width: selected ? 36 : 0,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          tab(ScanOutput.trichXuat, 'Trích xuất văn bản'),
          tab(ScanOutput.quet, 'Quét'),
          tab(ScanOutput.thanhWord, 'Thành Word'),
        ],
      ),
    );
  }

  Widget _bottomBar() {
    Widget side(IconData icon, String label, VoidCallback onTap) {
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _busy ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Icon(icon, size: 34),
                const SizedBox(height: 6),
                Text(label, style: const TextStyle(fontSize: 15)),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        side(Icons.photo_library_outlined, 'Nhập ảnh', _importImages),
        GestureDetector(
          onTap: _scan,
          child: Semantics(
            button: true,
            label: 'Chụp quét',
            child: Container(
              width: 88,
              height: 88,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFC4B5FD), width: 5),
              ),
              child: Container(
                decoration: const BoxDecoration(
                    shape: BoxShape.circle, color: Colors.white),
                child: _busy
                    ? const Padding(
                        padding: EdgeInsets.all(22),
                        child: CircularProgressIndicator(strokeWidth: 3),
                      )
                    : null,
              ),
            ),
          ),
        ),
        side(Icons.upload_file_outlined, 'Nhập tập tin', _importFiles),
      ],
    );
  }
}
