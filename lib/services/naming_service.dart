/// Tạo tên file theo mẫu, ví dụ `{ID}_{yyyyMMdd}_{HHmm}`.
class NamingService {
  static const variables = ['{ID}', '{yyyyMMdd}', '{HHmm}', '{stt}'];
  static const noIdPlaceholder = 'Ban_quet';

  static String two(int n) => n.toString().padLeft(2, '0');

  static String fill(String template,
      {required String id, required DateTime time, required int stt}) {
    final ymd = '${time.year}${two(time.month)}${two(time.day)}';
    final hm = '${two(time.hour)}${two(time.minute)}';
    final cleanId = sanitize(id);
    return template
        .replaceAll('{ID}', cleanId.isEmpty ? noIdPlaceholder : cleanId)
        .replaceAll('{yyyyMMdd}', ymd)
        .replaceAll('{HHmm}', hm)
        .replaceAll('{stt}', stt.toString().padLeft(3, '0'));
  }

  /// Bỏ ký tự không hợp lệ trong tên file Android/Windows.
  static String sanitize(String input) {
    var s = input.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F\x7F]'), '');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    s = s.replaceAll(RegExp(r'^[.\s_-]+|[.\s_-]+$'), '');
    if (s.length > 120) s = s.substring(0, 120);
    return s;
  }

  /// Thêm _2, _3... nếu tên đã có (so sánh không phân biệt hoa thường).
  static String unique(String name, Set<String> existingLower) {
    var base = sanitize(name);
    if (base.isEmpty) base = noIdPlaceholder;
    if (!existingLower.contains(base.toLowerCase())) return base;
    var i = 2;
    while (existingLower.contains('${base}_$i'.toLowerCase())) {
      i++;
    }
    return '${base}_$i';
  }

  static String build(String template,
      {required String id,
      required DateTime time,
      required int stt,
      required Set<String> existingLower}) {
    final t = template.trim().isEmpty ? '{ID}_{yyyyMMdd}_{HHmm}' : template;
    return unique(fill(t, id: id, time: time, stt: stt), existingLower);
  }
}
