import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/import_service.dart';
import '../scan/review_screen.dart';
import '../scan/scan_flow.dart';

/// Ảnh sang PDF: chọn nhiều ảnh rồi sắp xếp, xoay, gán mã, lưu PDF.
Future<void> imagesToPdf(BuildContext context, WidgetRef ref) async {
  final s = await readSettings(ref);
  final images = await ImportService.pickImages(s.quality);
  if (images.isEmpty || !context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => ReviewScreen(images: images)),
  );
}
