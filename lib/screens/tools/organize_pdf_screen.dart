import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/scan_document.dart';
import '../../providers/providers.dart';
import '../../services/document_repository.dart';
import '../../services/file_service.dart';
import '../../services/naming_service.dart';
import '../../services/pdf_service.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../scan/review_screen.dart';
import 'pdf_source.dart';

/// Sắp xếp và xoá trang PDF. Với tài liệu trong app sẽ ghi đè PDF của tài
/// liệu đó (có hỏi trước); với file từ máy sẽ lưu thành tài liệu mới.
class OrganizePdfScreen extends ConsumerStatefulWidget {
  const OrganizePdfScreen({super.key, this.document});
  final ScanDocument? document;

  @override
  ConsumerState<OrganizePdfScreen> createState() => _OrganizePdfScreenState();
}

class _OrganizePdfScreenState extends ConsumerState<OrganizePdfScreen> {
  PdfSource? _source;

  /// Thứ tự trang hiện tại (số trang gốc, đếm từ 0).
  List<int> _order = [];
  int _original = 0;

  @override
  void initState() {
    super.initState();
    final d = widget.document;
    if (d != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final path = await DocumentRepository.instance.pdfPath(d);
        await _load(PdfSource(path: path, name: d.name, doc: d));
      });
    }
  }

  Future<void> _load(PdfSource s) async {
    final n = await PdfService.pageCount(s.path);
    if (!mounted) return;
    setState(() {
      _source = s;
      _original = n;
      _order = List.generate(n, (i) => i);
    });
  }

  Future<void> _pick() async {
    final s = await pickPdfSources(context, ref);
    if (s.isEmpty || !mounted) return;
    final d = s.first.doc;
    if (d != null && d.kind == DocKind.images) {
      // Tài liệu dạng ảnh: sửa trực tiếp trên ảnh trang.
      final paths = await DocumentRepository.instance.pagePaths(d);
      if (!mounted) return;
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => ReviewScreen(images: paths, existing: d)),
      );
      return;
    }
    await _load(s.first);
  }

  bool get _changed =>
      _order.length != _original ||
      [for (var i = 0; i < _order.length; i++) _order[i] == i].contains(false);

  Future<void> _save() async {
    final src = _source!;
    if (_order.isEmpty) {
      showSnack(context, 'Phải giữ lại ít nhất 1 trang');
      return;
    }
    final repo = DocumentRepository.instance;
    final doc = src.doc;
    if (doc != null) {
      final removed = _original - _order.length;
      final ok = await confirm(
        context,
        title: 'Lưu thay đổi?',
        message: removed > 0
            ? 'PDF "${doc.name}" sẽ được ghi đè và mất $removed trang đã xoá.'
            : 'PDF "${doc.name}" sẽ được ghi đè theo thứ tự trang mới.',
        ok: 'Lưu',
      );
      if (!ok || !mounted) return;
    }
    final result = await runWithProgress<ScanDocument>(
        context, 'Đang lưu PDF…', (p) async {
      final tmp = await FileService.instance.tempDir();
      final out =
          '${tmp.path}/org_${DateTime.now().microsecondsSinceEpoch}.pdf';
      await PdfService.extractPages(src.path, _order, out);
      if (doc != null) return repo.replacePdf(doc, out);
      final names = {
        for (final d in await ref.read(documentsProvider.future))
          d.name.toLowerCase()
      };
      return repo.saveGeneratedPdf(
          out, NamingService.unique(src.name, names), '');
    });
    if (result == null || !mounted) return;
    await ref.read(documentsProvider.notifier).reload();
    if (!mounted) return;
    showSnack(context, 'Đã lưu ${result.name}');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final src = _source;
    return Scaffold(
      appBar: AppBar(title: const Text('Sắp xếp / xoá trang')),
      body: src == null
          ? Center(
              child: widget.document != null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: FilledButton.icon(
                          onPressed: _pick,
                          icon: const Icon(Icons.add),
                          label: const Text('Chọn PDF')),
                    ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(
                    '${src.name} · còn ${_order.length}/$_original trang. '
                    'Giữ và kéo để đổi thứ tự.',
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
                Expanded(
                  child: ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _order.length,
                    onReorderItem: (from, to) => setState(() {
                      _order.insert(to, _order.removeAt(from));
                    }),
                    itemBuilder: (context, i) => Card(
                      key: ValueKey('page${_order[i]}'),
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        minTileHeight: 60,
                        leading: const Icon(Icons.insert_drive_file_outlined,
                            color: AppColors.accent),
                        title: Text('Trang gốc ${_order[i] + 1}'),
                        subtitle: Text('Vị trí mới: ${i + 1}'),
                        trailing: IconButton(
                          tooltip: 'Xoá trang',
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.redAccent),
                          onPressed: () =>
                              setState(() => _order.removeAt(i)),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: src == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() =>
                            _order = List.generate(_original, (i) => i)),
                        child: const Text('Khôi phục'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: _changed ? _save : null,
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('Lưu'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
