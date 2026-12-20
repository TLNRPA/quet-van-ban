import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/providers.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/document_widgets.dart';
import '../documents/document_detail_screen.dart';
import '../documents/documents_screen.dart';
import '../scan/scan_screen.dart';
import '../tools/images_to_pdf.dart';
import '../tools/merge_pdf_screen.dart';
import '../tools/split_pdf_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docs = ref.watch(documentsProvider).value ?? const [];
    final recent = docs.take(6).toList();
    void openScan() => Navigator.push(
        context, MaterialPageRoute(builder: (_) => const ScanScreen()));
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Row(
            children: [
              const AppLogo(size: 52),
              const SizedBox(width: 14),
              const Expanded(
                child: Text('Quét Văn Bản',
                    style:
                        TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              ),
              IconButton.outlined(
                iconSize: 28,
                tooltip: 'Tìm kiếm',
                style: IconButton.styleFrom(
                    minimumSize: const Size(56, 56),
                    side: const BorderSide(color: AppColors.outline)),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const DocumentsScreen(standalone: true)),
                ),
                icon: const Icon(Icons.search),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Center(
            child: GestureDetector(
              onTap: openScan,
              child: Container(
                width: 210,
                height: 210,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    AppColors.accent.withValues(alpha: 0.35),
                    AppColors.surface,
                  ]),
                  border: Border.all(
                      color: const Color(0xFFB794F6), width: 2.5),
                  boxShadow: [
                    BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.45),
                        blurRadius: 48,
                        spreadRadius: 2),
                  ],
                ),
                child: const Icon(Icons.document_scanner_rounded,
                    size: 96, color: Color(0xFFEDE9FE)),
              ),
            ),
          ),
          const SizedBox(height: 28),
          SizedBox(
            height: 64,
            child: FilledButton.icon(
              onPressed: openScan,
              icon: const Icon(Icons.photo_camera_outlined, size: 28),
              label: const Text('Quét ngay',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _tool(context, Icons.join_full_outlined, 'Ghép PDF',
                  () => _push(context, const MergePdfScreen())),
              const SizedBox(width: 12),
              _tool(context, Icons.call_split, 'Tách PDF',
                  () => _push(context, const SplitPdfScreen())),
              const SizedBox(width: 12),
              _tool(context, Icons.image_outlined, 'Ảnh sang PDF',
                  () => imagesToPdf(context, ref)),
            ],
          ),
          const SizedBox(height: 24),
          SectionTitle(
            'Gần đây',
            trailing: TextButton(
              onPressed: () => ref.read(navIndexProvider.notifier).set(1),
              child: const Row(children: [
                Text('Xem tất cả', style: TextStyle(fontSize: 16)),
                Icon(Icons.chevron_right),
              ]),
            ),
          ),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('Chưa có tài liệu. Bấm "Quét ngay" để bắt đầu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted)),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recent.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 112,
              ),
              itemBuilder: (context, i) => RecentCard(
                doc: recent[i],
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          DocumentDetailScreen(docId: recent[i].id!)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _push(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  Widget _tool(
      BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: SizedBox(
        height: 116,
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 32, color: const Color(0xFFC4B5FD)),
                const SizedBox(height: 10),
                Text(label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
