import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/scan_document.dart';
import '../../providers/providers.dart';
import '../../services/document_repository.dart';
import '../../services/email_service.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../scan/review_screen.dart';
import '../tools/organize_pdf_screen.dart';
import 'doc_actions.dart';

/// Chi tiết một tài liệu: trang, text, và các thao tác.
class DocumentDetailScreen extends ConsumerStatefulWidget {
  const DocumentDetailScreen(
      {super.key, required this.docId, this.showText = false});
  final int docId;
  final bool showText;

  @override
  ConsumerState<DocumentDetailScreen> createState() =>
      _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends ConsumerState<DocumentDetailScreen> {
  late bool _textExpanded = widget.showText;

  final _repo = DocumentRepository.instance;

  Future<void> _ocr(ScanDocument d, {required bool word}) async {
    final updated = await runWithProgress<ScanDocument>(
      context,
      word ? 'Đang xuất Word…' : 'Đang trích xuất văn bản…',
      (p) => _repo.ocrAndSave(d, makeDocx: word, onProgress: p),
    );
    if (updated == null || !mounted) return;
    await ref.read(documentsProvider.notifier).reload();
    if (!mounted) return;
    setState(() => _textExpanded = true);
    if (updated.ocrText.trim().isEmpty) {
      showSnack(
          context,
          d.kind == DocKind.pdf
              ? 'PDF này là ảnh scan, không có chữ sẵn để lấy.'
              : 'Không nhận dạng được chữ nào.');
    } else {
      showSnack(context, word ? 'Đã tạo file Word' : 'Đã trích xuất văn bản');
    }
  }

  Future<void> _editPages(ScanDocument d) async {
    if (d.kind == DocKind.images) {
      final paths = await _repo.pagePaths(d);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ReviewScreen(images: paths, existing: d)),
      );
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OrganizePdfScreen(document: d)),
      );
    }
  }

  Future<void> _shareFile(String path) async {
    if (!await File(path).exists()) {
      if (mounted) showSnack(context, 'Chưa có file');
      return;
    }
    await EmailService.share([path]);
  }

  @override
  Widget build(BuildContext context) {
    final docs = ref.watch(documentsProvider).value;
    final d = docs?.where((e) => e.id == widget.docId).firstOrNull;
    if (docs == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (d == null) {
      return Scaffold(
          appBar: AppBar(), body: const Center(child: Text('Tài liệu đã bị xoá')));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(d.name, overflow: TextOverflow.ellipsis),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) async {
              switch (v) {
                case 'rename':
                  await renameDocument(context, ref, d);
                case 'pdf':
                  await _shareFile(await _repo.pdfPath(d));
                case 'docx':
                  await _shareFile(await _repo.docxPath(d));
                case 'txt':
                  await _shareFile(await _repo.txtPath(d));
                case 'delete':
                  if (await deleteDocuments(context, ref, [d]) && mounted) {
                    Navigator.pop(this.context);
                  }
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'rename', child: Text('Đổi tên')),
              const PopupMenuItem(value: 'pdf', child: Text('Chia sẻ PDF')),
              if (d.hasDocx)
                const PopupMenuItem(value: 'docx', child: Text('Chia sẻ Word')),
              if (d.hasTxt)
                const PopupMenuItem(
                    value: 'txt', child: Text('Chia sẻ file text')),
              const PopupMenuItem(
                  value: 'delete',
                  child: Text('Xoá', style: TextStyle(color: Colors.redAccent))),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _infoCard(d),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => emailDocuments(context, ref, [d]),
                  icon: const Icon(Icons.mail_outline),
                  label: const Text('Gửi email'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => shareDocuments([d]),
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Chia sẻ'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.05,
            children: [
              _action(Icons.qr_code_2, 'Gán mã',
                  () => assignCodeToDocument(context, ref, d)),
              _action(Icons.drive_file_rename_outline, 'Đổi tên',
                  () => renameDocument(context, ref, d)),
              _action(Icons.text_snippet_outlined, 'Trích xuất văn bản',
                  () => _ocr(d, word: false)),
              _action(Icons.description_outlined, 'Thành Word',
                  () => _ocr(d, word: true)),
              _action(
                  Icons.view_carousel_outlined,
                  d.kind == DocKind.images ? 'Sửa trang' : 'Sắp xếp / xoá trang',
                  () => _editPages(d)),
              _action(Icons.delete_outline, 'Xoá', () async {
                if (await deleteDocuments(context, ref, [d]) && mounted) {
                  Navigator.pop(this.context);
                }
              }, danger: true),
            ],
          ),
          const SizedBox(height: 16),
          if (d.ocrText.trim().isNotEmpty) _textCard(d),
          if (d.kind == DocKind.images) ...[
            const SectionTitle('Các trang'),
            _pagesGrid(d),
          ],
        ],
      ),
    );
  }

  Widget _infoCard(ScanDocument d) {
    final tags = [
      'PDF',
      if (d.hasDocx) 'Word',
      if (d.hasTxt) 'Text',
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            DocThumbLarge(doc: d),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.name,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(d.code.isEmpty ? 'Chưa có mã' : 'Mã: ${d.code}',
                      style: TextStyle(
                          color: d.code.isEmpty
                              ? AppColors.textMuted
                              : AppColors.accent,
                          fontWeight: FontWeight.w600)),
                  Text('${fmtTime(d.createdAt)} ${fmtDate(d.createdAt)}',
                      style: const TextStyle(color: AppColors.textMuted)),
                  Text('${d.pageCount} trang · ${tags.join(', ')}',
                      style: const TextStyle(color: AppColors.textMuted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _action(IconData icon, String label, VoidCallback onTap,
      {bool danger = false}) {
    final color = danger ? Colors.redAccent : AppColors.accent;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 30),
              const SizedBox(height: 8),
              Text(label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _textCard(ScanDocument d) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Văn bản trích xuất',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  tooltip: 'Copy',
                  icon: const Icon(Icons.copy),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: d.ocrText));
                    if (mounted) showSnack(context, 'Đã copy văn bản');
                  },
                ),
                IconButton(
                  tooltip: _textExpanded ? 'Thu gọn' : 'Mở rộng',
                  icon: Icon(_textExpanded ? Icons.expand_less : Icons.expand_more),
                  onPressed: () => setState(() => _textExpanded = !_textExpanded),
                ),
              ],
            ),
            SelectableText(
              _textExpanded || d.ocrText.length < 400
                  ? d.ocrText
                  : '${d.ocrText.substring(0, 400)}…',
              style: const TextStyle(height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pagesGrid(ScanDocument d) {
    return FutureBuilder<List<String>>(
      future: _repo.pagePaths(d),
      builder: (context, snap) {
        final paths = snap.data ?? const [];
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: paths.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.72),
          itemBuilder: (context, i) => GestureDetector(
            onTap: () => openPageViewer(context, paths[i], 'Trang ${i + 1}'),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(File(paths[i]),
                  key: ValueKey(paths[i]),
                  fit: BoxFit.cover,
                  cacheWidth: 300,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.broken_image_outlined)),
            ),
          ),
        );
      },
    );
  }
}

class DocThumbLarge extends StatelessWidget {
  const DocThumbLarge({super.key, required this.doc});
  final ScanDocument doc;

  @override
  Widget build(BuildContext context) {
    if (doc.kind != DocKind.images || doc.pages.isEmpty) {
      return Container(
        width: 72,
        height: 92,
        decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.picture_as_pdf_rounded,
            color: AppColors.accent, size: 40),
      );
    }
    return FutureBuilder<String>(
      future: DocumentRepository.instance.pagePath(doc, doc.pages.first),
      builder: (context, snap) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: snap.hasData
            ? Image.file(File(snap.data!),
                key: ValueKey(snap.data),
                width: 72,
                height: 92,
                fit: BoxFit.cover,
                cacheWidth: 220)
            : const SizedBox(width: 72, height: 92),
      ),
    );
  }
}
