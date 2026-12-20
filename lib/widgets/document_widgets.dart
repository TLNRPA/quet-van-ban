import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/scan_document.dart';
import '../services/document_repository.dart';
import '../theme.dart';
import 'common.dart';

/// Ảnh thu nhỏ trang đầu (tài liệu ảnh) hoặc biểu tượng PDF.
class DocThumb extends StatelessWidget {
  const DocThumb({super.key, required this.doc, this.size = 56});
  final ScanDocument doc;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size * 1.25,
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        doc.kind == DocKind.pdf
            ? Icons.picture_as_pdf_rounded
            : Icons.description_rounded,
        color: AppColors.accent,
        size: size * 0.5,
      ),
    );
    if (doc.kind != DocKind.images || doc.pages.isEmpty) return fallback;
    return FutureBuilder<String>(
      future: DocumentRepository.instance.pagePath(doc, doc.pages.first),
      builder: (context, snap) {
        if (!snap.hasData) return fallback;
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(
            File(snap.data!),
            width: size,
            height: size * 1.25,
            fit: BoxFit.cover,
            cacheWidth: (size * 3).round(),
            errorBuilder: (_, _, _) => fallback,
          ),
        );
      },
    );
  }
}

/// Thẻ tài liệu cho mục "Gần đây".
class RecentCard extends StatelessWidget {
  const RecentCard({super.key, required this.doc, required this.onTap});
  final ScanDocument doc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              DocThumb(doc: doc, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(doc.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(fmtTime(doc.createdAt),
                        style: const TextStyle(color: AppColors.textMuted)),
                    Text(
                        '${fmtDate(doc.createdAt)} · ${doc.pageCount} trang',
                        style: const TextStyle(color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dòng tài liệu trong danh sách "Tất cả tài liệu".
class DocListTile extends StatelessWidget {
  const DocListTile({
    super.key,
    required this.doc,
    required this.onTap,
    this.onLongPress,
    this.selected,
    this.trailing,
  });
  final ScanDocument doc;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// null = không ở chế độ chọn nhiều.
  final bool? selected;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tags = <String>[
      '${doc.pageCount} trang',
      if (doc.code.isNotEmpty) 'Mã ${doc.code}',
      if (doc.hasDocx) 'Word',
      if (doc.hasTxt) 'Text',
    ];
    return Card(
      clipBehavior: Clip.antiAlias,
      color: selected == true
          ? AppColors.accent.withValues(alpha: 0.25)
          : AppColors.surface,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (selected != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Icon(
                    selected! ? Icons.check_circle : Icons.circle_outlined,
                    color: selected! ? AppColors.accent : AppColors.textMuted,
                  ),
                ),
              DocThumb(doc: doc, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(doc.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                        '${fmtTime(doc.createdAt)} ${fmtDate(doc.createdAt)}',
                        style: const TextStyle(color: AppColors.textMuted)),
                    Text(tags.join(' · '),
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 13)),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
