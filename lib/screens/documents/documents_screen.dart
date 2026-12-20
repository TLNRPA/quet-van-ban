import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/scan_document.dart';
import '../../providers/providers.dart';
import '../../theme.dart';
import '../../widgets/document_widgets.dart';
import 'doc_actions.dart';
import 'document_detail_screen.dart';

/// Bỏ dấu tiếng Việt để tìm kiếm không phân biệt dấu.
String foldVietnamese(String s) {
  const groups = {
    'a': 'àáạảãâầấậẩẫăằắặẳẵ',
    'e': 'èéẹẻẽêềếệểễ',
    'i': 'ìíịỉĩ',
    'o': 'òóọỏõôồốộổỗơờớợởỡ',
    'u': 'ùúụủũưừứựửữ',
    'y': 'ỳýỵỷỹ',
    'd': 'đ',
  };
  final lower = s.toLowerCase();
  final sb = StringBuffer();
  for (final ch in lower.runes) {
    final c = String.fromCharCode(ch);
    var mapped = c;
    for (final e in groups.entries) {
      if (e.value.contains(c)) {
        mapped = e.key;
        break;
      }
    }
    sb.write(mapped);
  }
  return sb.toString();
}

bool matchesQuery(ScanDocument d, String q) {
  if (q.trim().isEmpty) return true;
  final f = foldVietnamese(q.trim());
  return foldVietnamese(d.name).contains(f) ||
      foldVietnamese(d.code).contains(f) ||
      foldVietnamese(d.ocrText).contains(f);
}

/// Danh sách tất cả tài liệu: tìm kiếm, chọn nhiều, gửi, chia sẻ, xoá.
class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key, this.standalone = false});

  /// true khi mở riêng từ nút tìm kiếm ở trang chủ.
  final bool standalone;

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  final _search = TextEditingController();
  final Set<int> _selected = {};
  bool _selecting = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggle(ScanDocument d) {
    setState(() {
      if (!_selected.remove(d.id)) _selected.add(d.id!);
      if (_selected.isEmpty) _selecting = false;
    });
  }

  List<ScanDocument> _selectedDocs(List<ScanDocument> all) =>
      all.where((d) => _selected.contains(d.id)).toList();

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(documentsProvider);
    final all = async.value ?? const <ScanDocument>[];
    final list = all.where((d) => matchesQuery(d, _search.text)).toList();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.standalone,
        title: _selecting
            ? Text('Đã chọn ${_selected.length}')
            : Text(widget.standalone ? 'Tìm kiếm' : 'Tất cả tài liệu'),
        actions: [
          if (_selecting) ...[
            IconButton(
              tooltip: 'Chọn tất cả',
              icon: const Icon(Icons.select_all),
              onPressed: () => setState(
                  () => _selected.addAll(list.map((d) => d.id!))),
            ),
            IconButton(
              tooltip: 'Bỏ chọn',
              icon: const Icon(Icons.close),
              onPressed: () => setState(() {
                _selected.clear();
                _selecting = false;
              }),
            ),
          ] else if (all.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => _selecting = true),
              child: const Text('Chọn'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _search,
              autofocus: widget.standalone,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Tìm theo tên, mã/ID hoặc chữ trong tài liệu',
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
            ),
          ),
          Expanded(
            child: async.isLoading && all.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                    ? Center(
                        child: Text(
                          all.isEmpty
                              ? 'Chưa có tài liệu nào.\nBấm "Quét ngay" ở Trang chủ để bắt đầu.'
                              : 'Không tìm thấy tài liệu phù hợp.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final d = list[i];
                          return DocListTile(
                            doc: d,
                            selected: _selecting ? _selected.contains(d.id) : null,
                            onTap: () {
                              if (_selecting) {
                                _toggle(d);
                              } else {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          DocumentDetailScreen(docId: d.id!)),
                                );
                              }
                            },
                            onLongPress: () => setState(() {
                              _selecting = true;
                              _selected.add(d.id!);
                            }),
                            trailing: _selecting
                                ? null
                                : PopupMenuButton<String>(
                                    onSelected: (v) async {
                                      switch (v) {
                                        case 'email':
                                          await emailDocuments(context, ref, [d]);
                                        case 'share':
                                          await shareDocuments([d]);
                                        case 'rename':
                                          await renameDocument(context, ref, d);
                                        case 'delete':
                                          await deleteDocuments(context, ref, [d]);
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                          value: 'email', child: Text('Gửi email')),
                                      PopupMenuItem(
                                          value: 'share', child: Text('Chia sẻ')),
                                      PopupMenuItem(
                                          value: 'rename', child: Text('Đổi tên')),
                                      PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Xoá',
                                              style: TextStyle(
                                                  color: Colors.redAccent))),
                                    ],
                                  ),
                          );
                        },
                      ),
          ),
          if (_selecting && _selected.isNotEmpty)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () =>
                            emailDocuments(context, ref, _selectedDocs(all)),
                        icon: const Icon(Icons.mail_outline),
                        label: const Text('Gửi email'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      iconSize: 28,
                      tooltip: 'Chia sẻ',
                      onPressed: () => shareDocuments(_selectedDocs(all)),
                      icon: const Icon(Icons.share_outlined),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      iconSize: 28,
                      tooltip: 'Xoá',
                      onPressed: () async {
                        if (await deleteDocuments(
                                context, ref, _selectedDocs(all)) &&
                            mounted) {
                          setState(() {
                            _selected.clear();
                            _selecting = false;
                          });
                        }
                      },
                      icon: const Icon(Icons.delete_outline,
                          color: Colors.redAccent),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
