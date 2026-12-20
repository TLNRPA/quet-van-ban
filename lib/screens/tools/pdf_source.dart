import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/scan_document.dart';
import '../../providers/providers.dart';
import '../../services/document_repository.dart';
import '../../services/import_service.dart';
import '../../theme.dart';
import '../../widgets/document_widgets.dart';

/// Một file PDF nguồn cho công cụ PDF: tài liệu trong app hoặc file trong máy.
class PdfSource {
  PdfSource({required this.path, required this.name, this.doc});
  final String path;
  final String name;
  final ScanDocument? doc;
}

/// Chọn PDF nguồn. [multiple] cho phép chọn nhiều.
Future<List<PdfSource>> pickPdfSources(BuildContext context, WidgetRef ref,
    {bool multiple = false}) async {
  final where = await showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            minTileHeight: 64,
            leading: const Icon(Icons.folder_copy_outlined,
                color: AppColors.accent),
            title: const Text('Tài liệu trong app'),
            onTap: () => Navigator.pop(ctx, 'app'),
          ),
          ListTile(
            minTileHeight: 64,
            leading: const Icon(Icons.upload_file_outlined,
                color: AppColors.accent),
            title: const Text('File PDF trong máy'),
            onTap: () => Navigator.pop(ctx, 'device'),
          ),
        ],
      ),
    ),
  );
  if (where == null || !context.mounted) return const [];
  if (where == 'device') {
    final picked = await ImportService.pickFiles(pdfOnly: true);
    final list = [
      for (final p in picked.pdfs) PdfSource(path: p.path, name: p.name)
    ];
    return multiple ? list : list.take(1).toList();
  }
  final docs = await ref.read(documentsProvider.future);
  if (!context.mounted) return const [];
  final chosen = await Navigator.push<List<ScanDocument>>(
    context,
    MaterialPageRoute(
        builder: (_) => _DocPicker(docs: docs, multiple: multiple)),
  );
  if (chosen == null) return const [];
  final repo = DocumentRepository.instance;
  return [
    for (final d in chosen)
      PdfSource(path: await repo.pdfPath(d), name: d.name, doc: d),
  ];
}

class _DocPicker extends StatefulWidget {
  const _DocPicker({required this.docs, required this.multiple});
  final List<ScanDocument> docs;
  final bool multiple;

  @override
  State<_DocPicker> createState() => _DocPickerState();
}

class _DocPickerState extends State<_DocPicker> {
  final List<ScanDocument> _picked = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.multiple ? 'Chọn tài liệu' : 'Chọn một tài liệu'),
      ),
      body: widget.docs.isEmpty
          ? const Center(child: Text('Chưa có tài liệu nào trong app'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: widget.docs.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final d = widget.docs[i];
                final idx = _picked.indexOf(d);
                return DocListTile(
                  doc: d,
                  selected: widget.multiple ? idx >= 0 : null,
                  trailing: widget.multiple && idx >= 0
                      ? CircleAvatar(radius: 14, child: Text('${idx + 1}'))
                      : null,
                  onTap: () {
                    if (!widget.multiple) {
                      Navigator.pop(context, [d]);
                      return;
                    }
                    setState(() => idx >= 0 ? _picked.remove(d) : _picked.add(d));
                  },
                );
              },
            ),
      bottomNavigationBar: widget.multiple
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: _picked.isEmpty
                      ? null
                      : () => Navigator.pop(context, _picked),
                  child: Text('Chọn ${_picked.length} tài liệu'),
                ),
              ),
            )
          : null,
    );
  }
}
