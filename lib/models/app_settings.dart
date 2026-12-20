import 'dart:convert';

/// Chất lượng ảnh khi nhập ảnh từ thư viện.
enum ImageQuality { cao, vua, thap }

extension ImageQualityX on ImageQuality {
  String get label => switch (this) {
        ImageQuality.cao => 'Cao (ảnh nét, file lớn)',
        ImageQuality.vua => 'Vừa',
        ImageQuality.thap => 'Thấp (file nhỏ)',
      };
  int get jpegQuality => switch (this) {
        ImageQuality.cao => 92,
        ImageQuality.vua => 80,
        ImageQuality.thap => 60,
      };
  double get maxSide => switch (this) {
        ImageQuality.cao => 3000,
        ImageQuality.vua => 2200,
        ImageQuality.thap => 1600,
      };
}

class AppSettings {
  const AppSettings({
    this.nameTemplate = defaultTemplate,
    this.counter = 0,
    this.recipients = const [],
    this.emailSubject = '{tên file}',
    this.emailBody = 'Gửi anh/chị tài liệu {tên file} (mã {ID}).',
    this.quality = ImageQuality.vua,
  });

  static const defaultTemplate = '{ID}_{yyyyMMdd}_{HHmm}';

  final String nameTemplate;

  /// Số thứ tự dùng cho biến {stt}, tăng sau mỗi tài liệu.
  final int counter;
  final List<String> recipients;
  final String emailSubject;
  final String emailBody;
  final ImageQuality quality;

  AppSettings copyWith({
    String? nameTemplate,
    int? counter,
    List<String>? recipients,
    String? emailSubject,
    String? emailBody,
    ImageQuality? quality,
  }) {
    return AppSettings(
      nameTemplate: nameTemplate ?? this.nameTemplate,
      counter: counter ?? this.counter,
      recipients: recipients ?? this.recipients,
      emailSubject: emailSubject ?? this.emailSubject,
      emailBody: emailBody ?? this.emailBody,
      quality: quality ?? this.quality,
    );
  }

  Map<String, String> toKeyValues() => {
        'name_template': nameTemplate,
        'counter': '$counter',
        'recipients': jsonEncode(recipients),
        'email_subject': emailSubject,
        'email_body': emailBody,
        'quality': quality.name,
      };

  factory AppSettings.fromKeyValues(Map<String, String> kv) {
    const d = AppSettings();
    return AppSettings(
      nameTemplate: kv['name_template'] ?? d.nameTemplate,
      counter: int.tryParse(kv['counter'] ?? '') ?? 0,
      recipients: kv['recipients'] == null
          ? const []
          : (jsonDecode(kv['recipients']!) as List).cast<String>(),
      emailSubject: kv['email_subject'] ?? d.emailSubject,
      emailBody: kv['email_body'] ?? d.emailBody,
      quality: ImageQuality.values.firstWhere(
        (q) => q.name == kv['quality'],
        orElse: () => d.quality,
      ),
    );
  }
}
