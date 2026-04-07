import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

Uint8List base64ToUint8List(String base64Value) {
  return Uint8List.fromList(base64.decode(base64Value));
}

String uint8ListToBase64(List<int> bytes) {
  return base64.encode(bytes);
}

Uint8List calculateHmacSha256(String key, List<int> message) {
  final digest = Hmac(sha256, utf8.encode(key)).convert(message);
  return Uint8List.fromList(digest.bytes);
}
