import 'package:flutter/foundation.dart';

typedef OnImagePasted = void Function(String filename, Uint8List bytes);

VoidCallback registerWebImagePasteListener(OnImagePasted onImagePasted) {
  return () {};
}
