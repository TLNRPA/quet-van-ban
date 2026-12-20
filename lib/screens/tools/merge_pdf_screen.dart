import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/providers.dart';
import '../../services/document_repository.dart';
import '../../services/file_service.dart';
import '../../services/naming_service.dart';
import '../../services/pdf_service.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../documents/document_detail_screen.dart';
import 'pdf_source.dart';

/// Ghép nhiều PDF thành một tài liệu mới.
class MergePdfScreen extends ConsumerStatefulWidget {
  const MergePdfScreen({super.key});

  @override
  ConsumerState<MergePdfScreen> createState() => _MergePdfScreenState();
}

class _MergePdfScreenState extends ConsumerState<MergePdfScreen> {
  final List<PdfSource> _items = [];

  Future<void> _add() async {
    final more = await pickPdfSources(context, ref, multiple: true);
    if (more.isNotEmpty) setState(() => _items.addAll(more));
  }

  Future<void> _merge() async {
    if (_items.length < 2) {
      showSnack(context, 'Chọn ít nhất 2 file PDF');
      return;
    }
    final now = DateTime.now();
    final suggested = 'Ghep_${now.year}${two(now.month)}${two(now.day)}_'
        '${two(now.hour)}${two(now.minute)}';
    final name = await promptText(context,
        title: 'Tên file sau khi ghép', initial: suggested, ok: 'Ghép');
    if (name == null || name.isEmpty || !mounted) return;
    final repo = DocumentRepository.instance;
    final doc = await runWithProgress(context, 'Đang ghép PDF…', (p) async {
      final tmp = await FileService.instance.tempDir();
      final out = '${tmp.path}/merge_${now.microsecondsSinceEpoch}.pdf';
      await PdfService.merge(_items.map((e) => e.path).toList(), out);
      final docs = await ref.read(documentsProvider.future);
      final unique = NamingService.unique(
          name, {for (final d in docs) d.name.toLowerCase()});
      return repo.saveGeneratedPdf(out, unique, '');
    });
    if (doc == null || !mounted) return;
    await ref.read(documentsProvider.notifier).reload();
    if (!mounted) return;
    Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (_) => DocumentDetailScreen(docId: doc.id!)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ghép PDF')),
      body: _items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.join_full_outlined,
                        size: 64, color: AppColors.accent),
                    const SizedBox(height: 12),
                    const Text('Chọn các file PDF cần ghép, rồi kéo để sắp xếp thứ tự.',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                        onPressed: _add,
                        icon: const Icon(Icons.add),
                        label: const Text('Chọn file PDF')),
                  ],
                ),
              ),
            )
          : ReorderableListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _items.length,
              onReorderItem: (from, to) => setState(() {
                _items.insert(to, _items.removeAt(from));
              }),
              itemBuilder: (context, i) => Card(
                key: ValueKey('${_items[i].path}#$i'),
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  minTileHeight: 64,
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text(_items[i].name,
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(_items[i].doc != null
                      ? 'Trong app · ${_items[i].doc!.pageCount} trang'
                      : 'Từ máy'),
                  trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _items.removeAt(i)),
                  ),
                ),
              ),
            ),
      bottomNavigationBar: _items.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                          onPressed: _add,
                          icon: const Icon(Icons.add),
                          label: const Text('Thêm')),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                          onPressed: _merge,
                          icon: const Icon(Icons.join_full),
                          label: Text('Ghép ${_items.length} file')),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
