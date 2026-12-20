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
import 'pdf_source.dart';

/// Tách PDF theo khoảng trang, mỗi khoảng thành một tài liệu mới.
class SplitPdfScreen extends ConsumerStatefulWidget {
  const SplitPdfScreen({super.key});

  @override
  ConsumerState<SplitPdfScreen> createState() => _SplitPdfScreenState();
}

class _SplitPdfScreenState extends ConsumerState<SplitPdfScreen> {
  PdfSource? _source;
  int _pages = 0;
  final _ranges = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ranges.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final s = await pickPdfSources(context, ref);
    if (s.isEmpty || !mounted) return;
    final count = await PdfService.pageCount(s.first.path);
    setState(() {
      _source = s.first;
      _pages = count;
      _ranges.text = count > 1 ? '1-${(count / 2).ceil()}, ${(count / 2).ceil() + 1}-$count' : '1';
      _error = null;
    });
  }

  void _eachPage() {
    setState(() =>
        _ranges.text = [for (var i = 1; i <= _pages; i++) '$i'].join(', '));
  }

  Future<void> _split() async {
    final src = _source!;
    List<List<int>> groups;
    try {
      groups = PdfService.parseRanges(_ranges.text, _pages);
    } on FormatException catch (e) {
      setState(() => _error = e.message);
      return;
    }
    setState(() => _error = null);
    final repo = DocumentRepository.instance;
    final saved = await runWithProgress<List<ScanDocument>>(
        context, 'Đang tách PDF…', (p) async {
      final tmp = await FileService.instance.tempDir();
      final names = {
        for (final d in await ref.read(documentsProvider.future))
          d.name.toLowerCase()
      };
      final out = <ScanDocument>[];
      for (var i = 0; i < groups.length; i++) {
        p('Đang tạo file ${i + 1}/${groups.length}…', i / groups.length);
        final g = groups[i];
        final label = g.length == 1
            ? 'p${g.first + 1}'
            : 'p${g.first + 1}-${g.last + 1}';
        final name = NamingService.unique('${src.name}_$label', names);
        names.add(name.toLowerCase());
        final path =
            '${tmp.path}/split_${DateTime.now().microsecondsSinceEpoch}.pdf';
        await PdfService.extractPages(src.path, g, path);
        out.add(await repo.saveGeneratedPdf(path, name, src.doc?.code ?? ''));
      }
      return out;
    });
    if (saved == null || !mounted) return;
    await ref.read(documentsProvider.notifier).reload();
    if (!mounted) return;
    showSnack(context, 'Đã tách thành ${saved.length} tài liệu');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final src = _source;
    return Scaffold(
      appBar: AppBar(title: const Text('Tách PDF')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              minTileHeight: 72,
              leading: const Icon(Icons.picture_as_pdf_rounded,
                  color: AppColors.accent, size: 36),
              title: Text(src?.name ?? 'Chưa chọn file'),
              subtitle: Text(src == null ? 'Bấm để chọn PDF' : '$_pages trang'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _pick,
            ),
          ),
          if (src != null) ...[
            const SizedBox(height: 20),
            TextField(
              controller: _ranges,
              keyboardType: TextInputType.text,
              decoration: InputDecoration(
                labelText: 'Khoảng trang',
                hintText: 'Ví dụ: 1-3, 4, 5-8',
                helperText: 'Mỗi khoảng thành một file riêng',
                errorText: _error,
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _eachPage,
                icon: const Icon(Icons.auto_awesome_motion_outlined),
                label: const Text('Mỗi trang một file'),
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: src == null
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                    onPressed: _pick,
                    icon: const Icon(Icons.add),
                    label: const Text('Chọn file PDF')),
              ),
            )
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                    onPressed: _split,
                    icon: const Icon(Icons.call_split),
                    label: const Text('Tách PDF')),
              ),
            ),
    );
  }
}
