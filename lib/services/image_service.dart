import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

/// Xoay ảnh bằng dart:ui (không cần thêm package), lưu ra PNG.
class ImageService {
  static Future<String> rotate(String path, int quarterTurns,
      {required String outPath}) async {
    final turns = quarterTurns % 4;
    if (turns == 0) return path;
    final bytes = await File(path).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final src = frame.image;
    final w = src.width.toDouble();
    final h = src.height.toDouble();
    final swap = turns.isOdd;
    final outW = swap ? h : w;
    final outH = swap ? w : h;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.translate(outW / 2, outH / 2);
    canvas.rotate(turns * math.pi / 2);
    canvas.translate(-w / 2, -h / 2);
    canvas.drawImage(src, ui.Offset.zero, ui.Paint());
    final picture = recorder.endRecording();
    final img = await picture.toImage(outW.round(), outH.round());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    src.dispose();
    img.dispose();
    codec.dispose();
    await File(outPath).writeAsBytes(data!.buffer.asUint8List(), flush: true);
    return outPath;
  }
}
