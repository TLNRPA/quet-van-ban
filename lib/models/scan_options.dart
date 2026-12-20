/// Chế độ quét: một tài liệu hoặc nhiều tài liệu liên tiếp.
enum ScanMode { don, hangLoat }

/// Khổ giấy dùng khi tạo PDF.
enum PaperSize { autoA4, letter, cccd, tuDo }

extension PaperSizeX on PaperSize {
  String get label => switch (this) {
        PaperSize.autoA4 => 'Tự nhận A4',
        PaperSize.letter => 'Letter',
        PaperSize.cccd => 'CCCD',
        PaperSize.tuDo => 'Tự do',
      };
  String get key => name;
  static PaperSize fromKey(String k) => PaperSize.values
      .firstWhere((p) => p.name == k, orElse: () => PaperSize.autoA4);
}

/// Đầu ra mong muốn sau khi quét (3 tab trên màn hình quét).
enum ScanOutput { trichXuat, quet, thanhWord }
