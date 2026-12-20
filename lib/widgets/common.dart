import 'package:material_ui/material_ui.dart';

import '../services/document_repository.dart';
import '../theme.dart';

String two(int n) => n.toString().padLeft(2, '0');
String fmtTime(DateTime d) => '${two(d.hour)}:${two(d.minute)}';
String fmtDate(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirm(BuildContext context,
    {required String title,
    required String message,
    String ok = 'Đồng ý',
    bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ')),
        FilledButton(
          style: danger
              ? FilledButton.styleFrom(
                  backgroundColor: Colors.redAccent, minimumSize: const Size(64, 44))
              : FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r ?? false;
}

Future<String?> promptText(BuildContext context,
    {required String title,
    String initial = '',
    String hint = '',
    String ok = 'Lưu'}) {
  final ctrl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Huỷ')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
          child: Text(ok),
        ),
      ],
    ),
  );
}

/// Chạy việc nặng với hộp thoại tiến độ; giao diện vẫn mượt vì việc nặng
/// chạy bất đồng bộ (isolate hoặc ML Kit native).
Future<T?> runWithProgress<T>(BuildContext context, String firstMessage,
    Future<T> Function(ProgressCallback progress) task) async {
  final message = ValueNotifier<String>(firstMessage);
  final value = ValueNotifier<double?>(null);
  final nav = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ValueListenableBuilder<double?>(
              valueListenable: value,
              builder: (_, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 20),
            ValueListenableBuilder<String>(
              valueListenable: message,
              builder: (_, m, _) => Text(m, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    ),
  );
  try {
    final r = await task((m, v) {
      message.value = m;
      value.value = v;
    });
    return r;
  } catch (e) {
    if (context.mounted) showSnack(context, 'Lỗi: $e');
    return null;
  } finally {
    nav.pop();
    message.dispose();
    value.dispose();
  }
}

/// Logo tròn kiểu ống kính + tài liệu.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFFB794F6), AppColors.accent, Color(0xFF5B34C9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Icon(Icons.document_scanner_rounded,
          color: Colors.white, size: size * 0.55),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800)),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
