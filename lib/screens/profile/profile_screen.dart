import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/app_settings.dart';
import '../../providers/providers.dart';
import '../../services/backup_service.dart';
import '../../services/naming_service.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Trang "Tôi": mẫu tên file, cài đặt email, chất lượng ảnh, sao lưu.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Tôi')),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              children: [
                const SectionTitle('Đặt tên file'),
                _Card(children: [
                  ListTile(
                    minTileHeight: 64,
                    leading: const Icon(Icons.badge_outlined,
                        color: AppColors.accent),
                    title: const Text('Mẫu tên file'),
                    subtitle: Text(
                        '${s.nameTemplate}\nVí dụ: ${NamingService.fill(s.nameTemplate, id: 'NV001', time: DateTime.now(), stt: s.counter + 1)}'),
                    isThreeLine: true,
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => _editTemplate(context, ref, s),
                  ),
                ]),
                const SectionTitle('Cài đặt email'),
                _Card(children: [
                  ListTile(
                    minTileHeight: 64,
                    leading: const Icon(Icons.contacts_outlined,
                        color: AppColors.accent),
                    title: const Text('Người nhận hay dùng'),
                    subtitle: Text(s.recipients.isEmpty
                        ? 'Chưa có'
                        : s.recipients.join(', ')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const _RecipientsScreen())),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    minTileHeight: 64,
                    leading: const Icon(Icons.subject, color: AppColors.accent),
                    title: const Text('Tiêu đề mẫu'),
                    subtitle: Text(s.emailSubject),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () async {
                      final v = await promptText(context,
                          title: 'Tiêu đề mẫu',
                          initial: s.emailSubject,
                          hint: 'Dùng {tên file}, {ID}');
                      if (v != null && v.isNotEmpty) {
                        await ref
                            .read(settingsProvider.notifier)
                            .save(s.copyWith(emailSubject: v));
                      }
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    minTileHeight: 64,
                    leading: const Icon(Icons.notes, color: AppColors.accent),
                    title: const Text('Nội dung mẫu'),
                    subtitle: Text(s.emailBody,
                        maxLines: 3, overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => _editBody(context, ref, s),
                  ),
                ]),
                const SectionTitle('Chất lượng ảnh'),
                _Card(children: [
                  RadioGroup<ImageQuality>(
                    groupValue: s.quality,
                    onChanged: (q) {
                      if (q != null) {
                        ref
                            .read(settingsProvider.notifier)
                            .save(s.copyWith(quality: q));
                      }
                    },
                    child: Column(children: [
                      for (final q in ImageQuality.values)
                        RadioListTile<ImageQuality>(
                          value: q,
                          title: Text(q.label),
                        ),
                    ]),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Text(
                      'Áp dụng khi nhập ảnh từ thư viện. Ảnh chụp bằng trình quét giữ nguyên chất lượng của máy.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                  ),
                ]),
                const SectionTitle('Sao lưu'),
                _Card(children: [
                  ListTile(
                    minTileHeight: 64,
                    leading: const Icon(Icons.archive_outlined,
                        color: AppColors.accent),
                    title: const Text('Xuất sao lưu (.zip)'),
                    subtitle: const Text('Toàn bộ tài liệu và cài đặt'),
                    onTap: () => _export(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    minTileHeight: 64,
                    leading: const Icon(Icons.unarchive_outlined,
                        color: AppColors.accent),
                    title: const Text('Nhập sao lưu (.zip)'),
                    subtitle: const Text('Thêm vào, không xoá tài liệu đang có'),
                    onTap: () => _import(context, ref),
                  ),
                ]),
                const SectionTitle('Thông tin'),
                const _Card(children: [
                  Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Quét Văn Bản xử lý mọi thứ trên máy: quét, nhận dạng chữ, '
                      'đọc barcode, tạo PDF/Word. App không gửi ảnh hay tài liệu '
                      'lên server nào. Email chỉ được gửi khi bạn tự bấm Gửi '
                      'trong app mail.\n\nThư viện PDF Syncfusion dùng theo giấy '
                      'phép Community.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                ]),
              ],
            ),
    );
  }

  Future<void> _editTemplate(
      BuildContext context, WidgetRef ref, AppSettings s) async {
    final ctrl = TextEditingController(text: s.nameTemplate);
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Mẫu tên file'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(hintText: '{ID}_{yyyyMMdd}_{HHmm}'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final v in NamingService.variables)
                    ActionChip(
                      label: Text(v),
                      onPressed: () {
                        final sel = ctrl.selection;
                        final t = ctrl.text;
                        final pos = sel.isValid ? sel.start : t.length;
                        final end = sel.isValid ? sel.end : t.length;
                        ctrl.text = t.replaceRange(pos, end, v);
                        ctrl.selection =
                            TextSelection.collapsed(offset: pos + v.length);
                        setState(() {});
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Ví dụ: ${NamingService.fill(ctrl.text, id: 'NV001', time: DateTime.now(), stt: s.counter + 1)}',
                style: const TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 4),
              const Text(
                '{ID}: mã đã gán · {stt}: số thứ tự tăng dần. Trùng tên sẽ thêm _2, _3.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () {
                  ctrl.text = AppSettings.defaultTemplate;
                  setState(() {});
                },
                child: const Text('Mặc định')),
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Huỷ')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (v == null || v.isEmpty) return;
    await ref.read(settingsProvider.notifier).save(s.copyWith(nameTemplate: v));
  }

  Future<void> _editBody(
      BuildContext context, WidgetRef ref, AppSettings s) async {
    final ctrl = TextEditingController(text: s.emailBody);
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nội dung mẫu'),
        content: TextField(
          controller: ctrl,
          minLines: 4,
          maxLines: 8,
          decoration: const InputDecoration(hintText: 'Dùng {tên file}, {ID}'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Huỷ')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (v == null) return;
    await ref.read(settingsProvider.notifier).save(s.copyWith(emailBody: v));
  }

  Future<void> _export(BuildContext context) async {
    final bytes = await runWithProgress(
        context, 'Đang tạo file sao lưu…', (_) => BackupService.export());
    if (bytes == null) return;
    final now = DateTime.now();
    final name = 'QuetVanBan_saoluu_${now.year}${two(now.month)}${two(now.day)}'
        '_${two(now.hour)}${two(now.minute)}.zip';
    final uri = await FilePicker.saveFile(
        fileName: name, bytes: bytes, mimeType: 'application/zip');
    if (uri != null && context.mounted) showSnack(context, 'Đã lưu $name');
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final file = await FilePicker.pickFile(
        type: FileType.custom, allowedExtensions: const ['zip']);
    if (file == null || !context.mounted) return;
    final restore = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nhập sao lưu'),
        content: const Text(
            'Tài liệu trong bản sao lưu sẽ được thêm vào, tài liệu đang có giữ nguyên '
            '(trùng tên sẽ thêm _2, _3).\n\nCó thay cài đặt hiện tại (mẫu tên, '
            'email, chất lượng ảnh) bằng cài đặt trong bản sao lưu không?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Giữ cài đặt hiện tại')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Thay cài đặt'),
          ),
        ],
      ),
    );
    if (restore == null || !context.mounted) return;
    final count = await runWithProgress(context, 'Đang nhập sao lưu…',
        (_) async => BackupService.import(await file.readAsBytes(),
            restoreSettings: restore));
    if (count == null) return;
    await ref.read(documentsProvider.notifier).reload();
    await ref.read(settingsProvider.notifier).reload();
    if (context.mounted) showSnack(context, 'Đã nhập $count tài liệu');
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      );
}

class _RecipientsScreen extends ConsumerWidget {
  const _RecipientsScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).value;
    final list = s?.recipients ?? const <String>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Người nhận hay dùng')),
      body: list.isEmpty
          ? const Center(
              child: Text('Chưa có người nhận',
                  style: TextStyle(color: AppColors.textMuted)))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) => Card(
                child: ListTile(
                  minTileHeight: 60,
                  leading: const Icon(Icons.person_outline),
                  title: Text(list[i]),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: Colors.redAccent),
                    onPressed: () => ref.read(settingsProvider.notifier).save(
                        s!.copyWith(recipients: [...list]..removeAt(i))),
                  ),
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: s == null
            ? null
            : () async {
                final v = await promptText(context,
                    title: 'Thêm người nhận',
                    hint: 'ten@congty.com',
                    ok: 'Thêm');
                if (v == null || v.isEmpty) return;
                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
                  if (context.mounted) showSnack(context, 'Email không hợp lệ');
                  return;
                }
                if (list.contains(v)) return;
                await ref
                    .read(settingsProvider.notifier)
                    .save(s.copyWith(recipients: [...list, v]));
              },
        icon: const Icon(Icons.add),
        label: const Text('Thêm'),
      ),
    );
  }
}
