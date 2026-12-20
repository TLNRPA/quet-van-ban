import 'package:material_ui/material_ui.dart';

import '../services/permission_service.dart';
import '../theme.dart';

/// Hướng dẫn khi người dùng từ chối quyền.
class PermissionHelp extends StatelessWidget {
  const PermissionHelp({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.extra,
  });
  final String title;
  final String message;
  final VoidCallback? onRetry;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography_outlined,
                size: 64, color: AppColors.accent),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: PermissionService.openSettings,
              icon: const Icon(Icons.settings),
              label: const Text('Mở Cài đặt'),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('Thử lại')),
            ],
            if (extra != null) ...[const SizedBox(height: 12), extra!],
          ],
        ),
      ),
    );
  }
}

/// Hộp thoại khi bị từ chối quyền camera lúc quét: vẫn cho Nhập ảnh.
Future<bool> showCameraDeniedDialog(BuildContext context) async {
  final r = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Chưa có quyền camera'),
      content: const Text(
          'App cần quyền camera để quét giấy tờ. Bạn có thể bật trong '
          'Cài đặt > Ứng dụng > Quét Văn Bản > Quyền > Camera.\n\n'
          'Trong lúc chưa bật, bạn vẫn dùng được "Nhập ảnh" từ thư viện.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, 'settings'),
            child: const Text('Mở Cài đặt')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: () => Navigator.pop(ctx, 'import'),
          child: const Text('Nhập ảnh'),
        ),
      ],
    ),
  );
  if (r == 'settings') await PermissionService.openSettings();
  return r == 'import';
}
