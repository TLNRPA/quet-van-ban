import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/scan_options.dart';
import '../../theme.dart';
import '../scan/scan_screen.dart';
import 'images_to_pdf.dart';
import 'merge_pdf_screen.dart';
import 'organize_pdf_screen.dart';
import 'split_pdf_screen.dart';

class ToolsScreen extends ConsumerWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void push(Widget w) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    final items = <(IconData, String, String, VoidCallback)>[
      (Icons.join_full_outlined, 'Ghép PDF', 'Gộp nhiều PDF thành một',
          () => push(const MergePdfScreen())),
      (Icons.call_split, 'Tách PDF', 'Tách theo khoảng trang',
          () => push(const SplitPdfScreen())),
      (Icons.image_outlined, 'Ảnh sang PDF', 'Chọn nhiều ảnh, xuất 1 PDF',
          () => imagesToPdf(context, ref)),
      (Icons.swap_vert, 'Sắp xếp & xoá trang', 'Đổi thứ tự, bỏ trang thừa',
          () => push(const OrganizePdfScreen())),
      (Icons.text_snippet_outlined, 'Trích xuất văn bản', 'Quét rồi lấy chữ',
          () => push(const ScanScreen(initialOutput: ScanOutput.trichXuat))),
      (Icons.description_outlined, 'Thành Word', 'Quét rồi xuất .docx',
          () => push(const ScanScreen(initialOutput: ScanOutput.thanhWord))),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Công cụ')),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.05,
        ),
        itemBuilder: (context, i) {
          final (icon, title, sub, onTap) = items[i];
          return Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 36, color: const Color(0xFFC4B5FD)),
                    const SizedBox(height: 12),
                    Text(title,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(sub,
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 13)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
