import 'dart:convert';

/// Loại tài liệu: ảnh các trang (quét/nhập ảnh) hoặc file PDF có sẵn.
enum DocKind { images, pdf }

/// Một tài liệu đã lưu trong app.
class ScanDocument {
  ScanDocument({
    this.id,
    required this.name,
    required this.code,
    required this.createdAt,
    required this.updatedAt,
    required this.kind,
    required this.folder,
    required this.pages,
    required this.pageCount,
    this.paper = 'autoA4',
    this.ocrText = '',
    this.hasDocx = false,
    this.hasTxt = false,
  });

  final int? id;
  final String name;
  final String code;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DocKind kind;

  /// Thư mục con trong thư mục `docs` của app (đường dẫn tương đối).
  final String folder;

  /// Tên file ảnh các trang theo thứ tự (chỉ với [DocKind.images]).
  final List<String> pages;
  final int pageCount;
  final String paper;
  final String ocrText;
  final bool hasDocx;
  final bool hasTxt;

  ScanDocument copyWith({
    int? id,
    String? name,
    String? code,
    DateTime? updatedAt,
    List<String>? pages,
    int? pageCount,
    String? paper,
    String? ocrText,
    bool? hasDocx,
    bool? hasTxt,
  }) {
    return ScanDocument(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      kind: kind,
      folder: folder,
      pages: pages ?? this.pages,
      pageCount: pageCount ?? this.pageCount,
      paper: paper ?? this.paper,
      ocrText: ocrText ?? this.ocrText,
      hasDocx: hasDocx ?? this.hasDocx,
      hasTxt: hasTxt ?? this.hasTxt,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'code': code,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'kind': kind.name,
        'folder': folder,
        'pages': jsonEncode(pages),
        'page_count': pageCount,
        'paper': paper,
        'ocr_text': ocrText,
        'has_docx': hasDocx ? 1 : 0,
        'has_txt': hasTxt ? 1 : 0,
      };

  factory ScanDocument.fromMap(Map<String, Object?> m) {
    return ScanDocument(
      id: m['id'] as int?,
      name: m['name'] as String,
      code: (m['code'] as String?) ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int),
      kind: (m['kind'] as String) == 'pdf' ? DocKind.pdf : DocKind.images,
      folder: m['folder'] as String,
      pages: (jsonDecode((m['pages'] as String?) ?? '[]') as List)
          .cast<String>(),
      pageCount: (m['page_count'] as int?) ?? 0,
      paper: (m['paper'] as String?) ?? 'autoA4',
      ocrText: (m['ocr_text'] as String?) ?? '',
      hasDocx: (m['has_docx'] as int?) == 1,
      hasTxt: (m['has_txt'] as int?) == 1,
    );
  }
}
