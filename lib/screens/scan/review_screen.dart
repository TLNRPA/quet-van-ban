import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/scan_document.dart';
import '../../models/scan_options.dart';
import '../../providers/providers.dart';
import '../../services/barcode_service.dart';
import '../../services/document_repository.dart';
import '../../services/file_service.dart';
import '../../services/image_service.dart';
import '../../services/import_service.dart';
import '../../services/naming_service.dart';
import '../../services/scanner_service.dart';
import '../../theme.dart';
import '../../widgets/assign_code_sheet.dart';
import '../../widgets/common.dart';
import 'scan_flow.dart';

/// Một nhóm trang sẽ thành một tài liệu.
class _Group {
  _Group({this.code = '', List<String>? pages}) : pages = pages ?? [];
  String code;
  final List<String> pages;
}

/// Xem trước sau khi quét: sắp xếp, xoá, xoay trang, gán mã, rồi lưu.
/// Cũng dùng để sửa trang của tài liệu đã có ([existing]).
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({
    super.key,
    required this.images,
    this.paper = PaperSize.autoA4,
    this.output = ScanOutput.quet,
    this.mode = ScanMode.don,
    this.splitByBarcode = false,
    this.existing,
  });

  final List<String> images;
  final PaperSize paper;
  final ScanOutput output;
  final ScanMode mode;
  final bool splitByBarcode;
  final ScanDocument? existing;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  late final List<_Group> _groups;
  late PaperSize _paper = widget.paper;
  bool _detecting = false;
  String _detectMsg = '';

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _groups = [
      _Group(code: widget.existing?.code ?? '', pages: [...widget.images])
    ];
    if (widget.existing != null) {
      _paper = PaperSizeX.fromKey(widget.existing!.paper);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _autoDetect());
    }
  }

  /// Tự đọc barcode trên các trang vừa quét. Hàng loạt: mỗi barcode mới bắt
  /// đầu một tài liệu mới.
  Future<void> _autoDetect() async {
    final pages = [..._groups.expand((g) => g.pages)];
    if (pages.isEmpty) return;
    setState(() {
      _detecting = true;
      _detectMsg = 'Đang tìm barcode…';
    });
    final svc = BarcodeService();
    final codes = <String?>[];
    try {
      for (var i = 0; i < pages.length; i++) {
        if (!mounted) return;
        setState(() => _detectMsg = 'Đang tìm barcode trang ${i + 1}/${pages.length}…');
        final found = await svc.read(pages[i]);
        codes.add(found.isEmpty ? null : found.first);
      }
    } catch (_) {
      // Không đọc được barcode thì vẫn cho lưu và gán mã tay.
    } finally {
      await svc.close();
    }
    if (!mounted) return;
    setState(() {
      _detecting = false;
      if (codes.length != pages.length) return;
      if (widget.splitByBarcode) {
        final groups = <_Group>[];
        for (var i = 0; i < pages.length; i++) {
          final c = codes[i];
          if (groups.isEmpty || (c != null && c != groups.last.code)) {
            groups.add(_Group(code: c ?? ''));
          }
          groups.last.pages.add(pages[i]);
        }
        _groups
          ..clear()
          ..addAll(groups);
      } else {
        final first = codes.whereType<String>().firstOrNull;
        if (first != null && _groups.first.code.isEmpty) {
          _groups.first.code = first;
        }
      }
    });
    final found = _groups.where((g) => g.code.isNotEmpty).length;
    if (mounted && found > 0) {
      showSnack(
          context,
          widget.splitByBarcode
              ? 'Đã tách thành ${_groups.length} tài liệu theo barcode'
              : 'Đã đọc được mã ${_groups.first.code}');
    }
  }

  Future<String> _tempPath(String ext) async {
    final dir = await FileService.instance.tempDir();
    return '${dir.path}/r_${DateTime.now().microsecondsSinceEpoch}.$ext';
  }

  Future<void> _pageActions(int g, int i) async {
    final path = _groups[g].pages[i];
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _sheetItem(ctx, 'view', Icons.zoom_in, 'Xem lớn'),
            _sheetItem(ctx, 'right', Icons.rotate_right, 'Xoay phải 90°'),
            _sheetItem(ctx, 'left', Icons.rotate_left, 'Xoay trái 90°'),
            if (!_editing && i > 0)
              _sheetItem(ctx, 'split', Icons.call_split,
                  'Bắt đầu tài liệu mới từ trang này'),
            if (!_editing && g > 0 && i == 0)
              _sheetItem(ctx, 'mergeUp', Icons.merge,
                  'Gộp vào tài liệu phía trên'),
            _sheetItem(ctx, 'delete', Icons.delete_outline, 'Xoá trang',
                danger: true),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'view':
        await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => _PageViewer(path: path, title: 'Trang ${i + 1}')));
      case 'right' || 'left':
        final out = await _tempPath('png');
        final rotated =
            await ImageService.rotate(path, action == 'right' ? 1 : 3, outPath: out);
        imageCache.clear();
        setState(() => _groups[g].pages[i] = rotated);
      case 'split':
        setState(() {
          final rest = _groups[g].pages.sublist(i);
          _groups[g].pages.removeRange(i, _groups[g].pages.length);
          _groups.insert(g + 1, _Group(pages: rest));
        });
      case 'mergeUp':
        setState(() {
          _groups[g - 1].pages.addAll(_groups[g].pages);
          _groups.removeAt(g);
        });
      case 'delete':
        setState(() {
          _groups[g].pages.removeAt(i);
          if (_groups[g].pages.isEmpty && _groups.length > 1) {
            _groups.removeAt(g);
          }
        });
    }
  }

  Future<void> _assign(int g) async {
    final code = await showAssignCodeSheet(context,
        pageImages: _groups[g].pages, current: _groups[g].code);
    if (code != null && mounted) setState(() => _groups[g].code = code);
  }

  Future<void> _addPages() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _sheetItem(ctx, 'scan', Icons.document_scanner_outlined, 'Quét thêm trang'),
            _sheetItem(ctx, 'import', Icons.photo_library_outlined, 'Nhập ảnh'),
          ],
        ),
      ),
    );
    if (choice == null) return;
    List<String> more = const [];
    try {
      if (choice == 'scan') {
        more = await ScannerService.scan(pageLimit: 100);
      } else {
        final s = await readSettings(ref);
        more = await ImportService.pickImages(s.quality);
      }
    } catch (e) {
      if (mounted) showSnack(context, 'Không thêm được trang: $e');
    }
    if (more.isNotEmpty && mounted) {
      setState(() => _groups.last.pages.addAll(more));
    }
  }

  Future<void> _save() async {
    final groups = _groups.where((g) => g.pages.isNotEmpty).toList();
    if (groups.isEmpty) {
      showSnack(context, 'Chưa có trang nào');
      return;
    }
    final repo = DocumentRepository.instance;
    if (_editing) {
      final d = widget.existing!;
      final updated = await runWithProgress<ScanDocument>(
        context,
        'Đang lưu…',
        (p) => repo.updatePages(d.copyWith(paper: _paper.key), groups.first.pages,
            onProgress: p),
      );
      if (updated == null || !mounted) return;
      await ref.read(documentsProvider.notifier).reload();
      if (mounted) Navigator.pop(context, true);
      return;
    }
    final settings = await readSettings(ref);
    if (!mounted) return;
    final now = DateTime.now();
    final saved = await runWithProgress<List<ScanDocument>>(
      context,
      'Đang lưu…',
      (progress) async {
        final out = <ScanDocument>[];
        final reserved = <String>{};
        for (var i = 0; i < groups.length; i++) {
          final g = groups[i];
          final name = await repo.newName(
              settings.copyWith(counter: settings.counter + i), g.code, now,
              reserved: reserved);
          reserved.add(name.toLowerCase());
          final prefix =
              groups.length > 1 ? 'Tài liệu ${i + 1}/${groups.length}: ' : '';
          out.add(await repo.createFromImages(
            imagePaths: g.pages,
            name: name,
            code: g.code,
            paper: _paper,
            output: widget.output,
            onProgress: (m, v) => progress('$prefix$m', v),
          ));
        }
        return out;
      },
    );
    if (saved == null || !mounted) return;
    await ref.read(settingsProvider.notifier).bumpCounter(saved.length);
    await ref.read(documentsProvider.notifier).reload();
    if (!mounted) return;
    openSavedDocuments(context, saved,
        showText: widget.output != ScanOutput.quet);
  }

  String get _saveLabel {
    if (_editing) return 'Lưu thay đổi';
    final n = _groups.where((g) => g.pages.isNotEmpty).length;
    final suffix = n > 1 ? ' ($n tài liệu)' : '';
    return switch (widget.output) {
          ScanOutput.quet => 'Lưu PDF',
          ScanOutput.trichXuat => 'Trích xuất & lưu',
          ScanOutput.thanhWord => 'Xuất Word & lưu',
        } +
        suffix;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value;
    final total = _groups.fold<int>(0, (a, g) => a + g.pages.length);
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Sửa trang' : 'Xem trước ($total trang)'),
        actions: [
          PopupMenuButton<PaperSize>(
            tooltip: 'Khổ giấy',
            initialValue: _paper,
            onSelected: (p) => setState(() => _paper = p),
            itemBuilder: (_) => [
              for (final p in PaperSize.values)
                PopupMenuItem(value: p, child: Text(p.label)),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(children: [
                Text(_paper.label),
                const Icon(Icons.expand_more),
              ]),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_detecting)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(children: [
                const LinearProgressIndicator(),
                const SizedBox(height: 6),
                Text(_detectMsg,
                    style: const TextStyle(color: AppColors.textMuted)),
              ]),
            ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              itemCount: _groups.length,
              separatorBuilder: (_, _) => const SizedBox(height: 16),
              itemBuilder: (context, g) => _groupCard(g, settings?.nameTemplate),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _addPages,
                      icon: const Icon(Icons.add),
                      label: const Text('Thêm trang'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _detecting ? null : _save,
                      icon: const Icon(Icons.check),
                      label: Text(_saveLabel, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _groupCard(int g, String? template) {
    final group = _groups[g];
    final preview = template == null || _editing
        ? null
        : NamingService.fill(template,
            id: group.code, time: DateTime.now(), stt: 0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _groups.length > 1 ? 'Tài liệu ${g + 1}' : 'Tài liệu',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        group.code.isEmpty
                            ? 'Chưa có mã'
                            : 'Mã: ${group.code}',
                        style: TextStyle(
                            color: group.code.isEmpty
                                ? AppColors.textMuted
                                : AppColors.accent,
                            fontWeight: FontWeight.w600),
                      ),
                      if (preview != null)
                        Text('Tên dự kiến: $preview',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.textMuted, fontSize: 13)),
                    ],
                  ),
                ),
                if (!_editing)
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
                    onPressed: () => _assign(g),
                    icon: const Icon(Icons.qr_code_2),
                    label: const Text('Gán mã'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 190,
              child: ReorderableListView.builder(
                scrollDirection: Axis.horizontal,
                buildDefaultDragHandles: false,
                itemCount: group.pages.length,
                onReorderItem: (from, to) => setState(() {
                  final p = group.pages.removeAt(from);
                  group.pages.insert(to, p);
                }),
                itemBuilder: (context, i) => ReorderableDelayedDragStartListener(
                  key: ValueKey('${group.pages[i]}#$g#$i'),
                  index: i,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: _pageThumb(g, i),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            const Text('Giữ và kéo để sắp xếp · Chạm vào trang để xoay/xoá',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _pageThumb(int g, int i) {
    final path = _groups[g].pages[i];
    return GestureDetector(
      onTap: () => _pageActions(g, i),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.file(
              File(path),
              key: ValueKey(path),
              width: 130,
              height: 180,
              fit: BoxFit.cover,
              cacheWidth: 300,
              errorBuilder: (_, _, _) => Container(
                width: 130,
                height: 180,
                color: AppColors.surfaceHigh,
                child: const Icon(Icons.broken_image_outlined),
              ),
            ),
          ),
          Positioned(
            left: 6,
            top: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('${i + 1}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _sheetItem(BuildContext ctx, String value, IconData icon, String label,
    {bool danger = false}) {
  final color = danger ? Colors.redAccent : null;
  return ListTile(
    minTileHeight: 60,
    leading: Icon(icon, color: color ?? AppColors.accent),
    title: Text(label, style: TextStyle(fontSize: 16, color: color)),
    onTap: () => Navigator.pop(ctx, value),
  );
}

class _PageViewer extends StatelessWidget {
  const _PageViewer({required this.path, required this.title});
  final String path;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, title: Text(title)),
      body: InteractiveViewer(
        maxScale: 6,
        child: Center(child: Image.file(File(path))),
      ),
    );
  }
}

/// Mở trình xem một ảnh trang (dùng ở màn chi tiết).
void openPageViewer(BuildContext context, String path, String title) {
  Navigator.push(context,
      MaterialPageRoute(builder: (_) => _PageViewer(path: path, title: title)));
}
