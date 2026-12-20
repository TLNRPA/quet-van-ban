import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/scan_document.dart';
import '../../providers/providers.dart';
import '../../services/database_service.dart';
import '../../services/document_repository.dart';
import '../../services/email_service.dart';
import '../../services/naming_service.dart';
import '../../theme.dart';
import '../../widgets/assign_code_sheet.dart';
import '../../widgets/common.dart';

/// Gửi email một hoặc nhiều tài liệu: chọn người nhận rồi mở app mail.
Future<void> emailDocuments(
    BuildContext context, WidgetRef ref, List<ScanDocument> docs) async {
  if (docs.isEmpty) return;
  final settings = await ref.read(settingsProvider.future);
  if (!context.mounted) return;
  final recipients = await showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _RecipientsSheet(saved: settings.recipients),
  );
  if (recipients == null || !context.mounted) return;
  final repo = DocumentRepository.instance;
  final files = <String>[];
  for (final d in docs) {
    files.addAll(await repo.outputFiles(d));
  }
  if (files.isEmpty) {
    if (context.mounted) showSnack(context, 'Không tìm thấy file để đính kèm');
    return;
  }
  try {
    final opened = await EmailService.send(
        docs: docs,
        attachments: files,
        recipients: recipients,
        settings: settings);
    if (!opened && context.mounted) {
      showSnack(context, 'Không có app mail, đã mở bảng chia sẻ thay thế');
    }
  } catch (e) {
    if (context.mounted) showSnack(context, 'Không mở được app mail: $e');
  }
}

Future<void> shareDocuments(List<ScanDocument> docs) async {
  final repo = DocumentRepository.instance;
  final files = <String>[];
  for (final d in docs) {
    files.addAll(await repo.outputFiles(d));
  }
  if (files.isEmpty) return;
  await EmailService.share(files,
      subject: docs.map((d) => d.name).join(', '));
}

Future<ScanDocument?> renameDocument(
    BuildContext context, WidgetRef ref, ScanDocument d) async {
  final v = await promptText(context,
      title: 'Đổi tên', initial: d.name, hint: 'Tên file', ok: 'Đổi tên');
  if (v == null || v.isEmpty || v == d.name) return null;
  if (NamingService.sanitize(v).isEmpty) {
    if (context.mounted) showSnack(context, 'Tên không hợp lệ');
    return null;
  }
  final updated = await DocumentRepository.instance.rename(d, v);
  await ref.read(documentsProvider.notifier).reload();
  if (context.mounted && updated.name != NamingService.sanitize(v)) {
    showSnack(context, 'Tên đã có, đổi thành ${updated.name}');
  }
  return updated;
}

/// Gán mã cho tài liệu đã lưu và đặt lại tên theo mẫu.
Future<ScanDocument?> assignCodeToDocument(
    BuildContext context, WidgetRef ref, ScanDocument d) async {
  final repo = DocumentRepository.instance;
  final pages = d.kind == DocKind.images ? await repo.pagePaths(d) : <String>[];
  if (!context.mounted) return null;
  final code =
      await showAssignCodeSheet(context, pageImages: pages, current: d.code);
  if (code == null) return null;
  final s = await ref.read(settingsProvider.future);
  final existing = await DatabaseService.instance.allNames()
    ..remove(d.name.toLowerCase());
  final name = NamingService.build(s.nameTemplate,
      id: code, time: d.createdAt, stt: s.counter + 1, existingLower: existing);
  final updated = await repo.rename(d, name, code: code);
  await ref.read(settingsProvider.notifier).bumpCounter();
  await ref.read(documentsProvider.notifier).reload();
  if (context.mounted) showSnack(context, 'Đã đổi tên thành ${updated.name}');
  return updated;
}

Future<bool> deleteDocuments(
    BuildContext context, WidgetRef ref, List<ScanDocument> docs) async {
  final ok = await confirm(
    context,
    title: docs.length == 1 ? 'Xoá tài liệu?' : 'Xoá ${docs.length} tài liệu?',
    message: docs.length == 1
        ? '"${docs.first.name}" và các file PDF/Word/text của nó sẽ bị xoá khỏi máy. Không hoàn tác được.'
        : 'Các tài liệu đã chọn và file PDF/Word/text của chúng sẽ bị xoá khỏi máy. Không hoàn tác được.',
    ok: 'Xoá',
    danger: true,
  );
  if (!ok) return false;
  for (final d in docs) {
    await DocumentRepository.instance.delete(d);
  }
  await ref.read(documentsProvider.notifier).reload();
  return true;
}

class _RecipientsSheet extends StatefulWidget {
  const _RecipientsSheet({required this.saved});
  final List<String> saved;

  @override
  State<_RecipientsSheet> createState() => _RecipientsSheetState();
}

class _RecipientsSheetState extends State<_RecipientsSheet> {
  late final Set<String> _selected = {};
  final _extra = TextEditingController();

  @override
  void dispose() {
    _extra.dispose();
    super.dispose();
  }

  List<String> _result() {
    final extra = _extra.text
        .split(RegExp(r'[,;\s]+'))
        .map((e) => e.trim())
        .where((e) => e.contains('@'));
    return {..._selected, ...extra}.toList();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 16),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Gửi email',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text(
                'App mail sẽ mở với file đính kèm sẵn. Bạn kiểm tra rồi tự bấm Gửi.',
                style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 12),
            if (widget.saved.isEmpty)
              const Text(
                  'Chưa có người nhận hay dùng. Thêm ở trang Tôi > Cài đặt email.',
                  style: TextStyle(color: AppColors.textMuted)),
            for (final r in widget.saved)
              CheckboxListTile(
                value: _selected.contains(r),
                title: Text(r),
                onChanged: (v) => setState(
                    () => v == true ? _selected.add(r) : _selected.remove(r)),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _extra,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  labelText: 'Người nhận khác (tuỳ chọn)',
                  hintText: 'a@congty.com, b@congty.com'),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, _result()),
              icon: const Icon(Icons.mail_outline),
              label: const Text('Mở app mail'),
            ),
          ],
        ),
      ),
    );
  }
}
