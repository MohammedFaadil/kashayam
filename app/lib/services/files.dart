import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Copies a picked image out of the temporary cache so it survives app restarts.
Future<String> keepImage(String path, String prefix) async {
  final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/photos');
  await dir.create(recursive: true);
  final ext = path.contains('.') ? path.split('.').last : 'jpg';
  final target = '${dir.path}/${prefix}_${DateTime.now().microsecondsSinceEpoch}.$ext';
  await File(path).copy(target);
  return target;
}
