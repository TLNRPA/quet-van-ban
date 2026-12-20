import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:share_plus/share_plus.dart';

import '../models/app_settings.dart';
import '../models/scan_document.dart';

/// Mở app mail (Gmail/Outlook…) với file đính kèm sẵn. Người dùng tự bấm Gửi.
class EmailService {
  static String fillTemplate(String template, List<ScanDocument> docs) {
    final names = docs.map((d) => d.name).join(', ');
    final ids = docs.map((d) => d.code).where((c) => c.isNotEmpty).join(', ');
    return template.replaceAll('{tên file}', names).replaceAll('{ID}', ids);
  }

  /// Trả về true nếu đã mở app mail; false nếu phải dùng chia sẻ dự phòng.
  static Future<bool> send({
    required List<ScanDocument> docs,
    required List<String> attachments,
    required List<String> recipients,
    required AppSettings settings,
  }) async {
    final subject = fillTemplate(settings.emailSubject, docs);
    final body = fillTemplate(settings.emailBody, docs);
    try {
      await FlutterEmailSender.send(Email(
        subject: subject,
        body: body,
        recipients: recipients,
        attachmentPaths: attachments,
      ));
      return true;
    } on FlutterEmailSenderException {
      await SharePlus.instance.share(ShareParams(
        subject: subject,
        text: body,
        files: [for (final p in attachments) XFile(p)],
      ));
      return false;
    }
  }

  static Future<void> share(List<String> files, {String? subject}) async {
    await SharePlus.instance.share(ShareParams(
      subject: subject,
      files: [for (final p in files) XFile(p)],
    ));
  }
}
