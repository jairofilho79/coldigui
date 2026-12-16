import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

String _safeKey(String key) =>
    key.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

String _safeName(String name) =>
    name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

Future<Directory> _draftDir(String draftKey) async {
  final tmp = await getTemporaryDirectory();
  return Directory('${tmp.path}/contrib_drafts/${_safeKey(draftKey)}');
}

Future<String?> saveDraftMedia(
  String draftKey,
  int index,
  String filename,
  Uint8List bytes,
) async {
  try {
    final dir = await _draftDir(draftKey);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final file = File('${dir.path}/${index}_${_safeName(filename)}');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  } on Object {
    return null;
  }
}

Future<Uint8List?> readDraftMedia(String path) async {
  try {
    final file = File(path);
    if (!await file.exists()) return null;
    return await file.readAsBytes();
  } on Object {
    return null;
  }
}

Future<void> clearDraftMedia(String draftKey) async {
  try {
    final dir = await _draftDir(draftKey);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  } on Object {
    // Limpeza best-effort
  }
}
