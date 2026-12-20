import 'package:material_ui/material_ui.dart';

import '../screens/scan/barcode_camera_screen.dart';
import '../services/barcode_service.dart';
import '../theme.dart';
import 'common.dart';

/// "Gán mã": quét barcode bằng camera, đọc barcode trên trang đã quét, hoặc
/// gõ tay. Trả về mã (đã trim) hoặc null nếu huỷ.
Future<String?> showAssignCodeSheet(BuildContext context,
    {List<String> pageImages = const [], String current = ''}) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Gán mã',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            if (current.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Mã hiện tại: $current',
                    style: const TextStyle(color: AppColors.textMuted)),
              ),
            const SizedBox(height: 12),
            _option(ctx, 'camera', Icons.qr_code_scanner,
                'Quét barcode / QR bằng camera'),
            if (pageImages.isNotEmpty)
              _option(ctx, 'pages', Icons.document_scanner_outlined,
                  'Đọc barcode trên trang vừa quét'),
            _option(ctx, 'manual', Icons.keyboard_outlined, 'Gõ tay mã / ID'),
          ],
        ),
      ),
    ),
  );
  if (choice == null || !context.mounted) return null;
  switch (choice) {
    case 'camera':
      final v = await Navigator.push<String>(context,
          MaterialPageRoute(builder: (_) => const BarcodeCameraScreen()));
      return v?.trim();
    case 'pages':
      final codes = await runWithProgress<List<String>>(
          context, 'Đang tìm barcode trên trang…', (progress) async {
        final svc = BarcodeService();
        final found = <String>[];
        try {
          for (var i = 0; i < pageImages.length; i++) {
            progress('Đang đọc trang ${i + 1}/${pageImages.length}…',
                i / pageImages.length);
            for (final c in await svc.read(pageImages[i])) {
              if (!found.contains(c)) found.add(c);
            }
          }
        } finally {
          await svc.close();
        }
        return found;
      });
      if (!context.mounted || codes == null) return null;
      if (codes.isEmpty) {
        showSnack(context, 'Không thấy barcode trên trang. Hãy quét bằng camera hoặc gõ tay.');
        return null;
      }
      if (codes.length == 1) return codes.first;
      return showDialog<String>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('Chọn mã'),
          children: [
            for (final c in codes)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, c),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(c, style: const TextStyle(fontSize: 16)),
                ),
              ),
          ],
        ),
      );
    case 'manual':
      final v = await promptText(context,
          title: 'Nhập mã / ID',
          initial: current,
          hint: 'Ví dụ: mã nhân viên',
          ok: 'Gán mã');
      return (v == null || v.isEmpty) ? null : v;
  }
  return null;
}

Widget _option(BuildContext ctx, String value, IconData icon, String label) {
  return Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: 64,
        leading: Icon(icon, color: AppColors.accent),
        title: Text(label, style: const TextStyle(fontSize: 16)),
        onTap: () => Navigator.pop(ctx, value),
      ),
    ),
  );
}
