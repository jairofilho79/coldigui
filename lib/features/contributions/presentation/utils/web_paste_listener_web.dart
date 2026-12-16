import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

typedef OnImagePasted = void Function(String filename, Uint8List bytes);

VoidCallback registerWebImagePasteListener(OnImagePasted onImagePasted) {
  final listener = ((web.ClipboardEvent event) {
    final items = event.clipboardData?.items;
    if (items == null) return;
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      if (item.kind != 'file') continue;
      final type = item.type.toLowerCase();
      if (!type.startsWith('image/')) continue;
      final file = item.getAsFile();
      if (file == null) continue;
      final ext = switch (type) {
        'image/jpeg' || 'image/jpg' => 'jpg',
        'image/webp' => 'webp',
        _ => 'png',
      };
      final ts = DateTime.now().millisecondsSinceEpoch;
      final name = file.name.isNotEmpty ? file.name : 'print_colado_$ts.$ext';
      unawaited(() async {
        try {
          final buf = await file.arrayBuffer().toDart;
          onImagePasted(name, buf.toDart.asUint8List());
        } catch (_) {}
      }());
      break;
    }
  }).toJS;

  web.window.addEventListener('paste', listener);
  return () => web.window.removeEventListener('paste', listener);
}
