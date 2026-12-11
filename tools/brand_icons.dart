import 'dart:io';

import 'package:image/image.dart' as img;

void main(List<String> args) {
  final source = img.decodePng(File(args.single).readAsBytesSync());
  if (source == null || source.width != source.height) {
    throw FormatException('Choose a square PNG launcher icon.');
  }
  final appIcons = Directory('ios/Runner/Assets.xcassets/AppIcon.appiconset');
  final androidIcons = Directory('android/app/src/main/res');
  final targets = [
    ...appIcons.listSync().whereType<File>().where(
      (f) => f.path.endsWith('.png'),
    ),
    ...androidIcons
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('/ic_launcher.png')),
  ];
  for (final file in targets) {
    final original = img.decodePng(file.readAsBytesSync())!;
    final scaled = img.copyResize(
      source,
      width: original.width,
      height: original.height,
      interpolation: img.Interpolation.average,
    );
    file.writeAsBytesSync(img.encodePng(scaled.convert(numChannels: 3)));
  }
}
