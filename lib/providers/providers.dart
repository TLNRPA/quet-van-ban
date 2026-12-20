import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_settings.dart';
import '../models/scan_document.dart';
import '../services/database_service.dart';

/// Danh sách tài liệu, mới nhất trước.
class DocumentsNotifier extends AsyncNotifier<List<ScanDocument>> {
  @override
  Future<List<ScanDocument>> build() =>
      DatabaseService.instance.allDocuments();

  Future<void> reload() async {
    state = AsyncData(await DatabaseService.instance.allDocuments());
  }
}

final documentsProvider =
    AsyncNotifierProvider<DocumentsNotifier, List<ScanDocument>>(
        DocumentsNotifier.new);

/// Cài đặt người dùng (trang Tôi).
class SettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async =>
      AppSettings.fromKeyValues(await DatabaseService.instance.readSettings());

  Future<void> save(AppSettings s) async {
    await DatabaseService.instance.writeSettings(s.toKeyValues());
    state = AsyncData(s);
  }

  /// Tăng bộ đếm {stt} sau khi lưu [n] tài liệu.
  Future<void> bumpCounter([int n = 1]) async {
    final s = await future;
    await save(s.copyWith(counter: s.counter + n));
  }

  Future<void> reload() async {
    state = AsyncData(
        AppSettings.fromKeyValues(await DatabaseService.instance.readSettings()));
  }
}

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

/// Tab đang chọn ở thanh điều hướng dưới.
class NavIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void set(int i) => state = i;
}

final navIndexProvider = NotifierProvider<NavIndexNotifier, int>(NavIndexNotifier.new);
