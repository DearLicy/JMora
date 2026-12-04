import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart';

abstract final class JmCrypto {
  static const String tokenSecret = '185Hcomic3PAPP7R';
  static const String tokenSecret2 = '18comicAPPContent';
  static const String domainSecret = 'diosfjckwpqpdfjkvnqQjsik';

  static String md5Hex(String value) =>
      md5.convert(utf8.encode(value)).toString();

  static String tokenFor(int timestamp, {String secret = tokenSecret}) =>
      md5Hex('$timestamp$secret');

  static String tokenParam(int timestamp, {String version = '2.1.14'}) =>
      '$timestamp,$version';

  static Uint8List _aesKeyText(String keyText) =>
      Uint8List.fromList(ascii.encode(keyText));

  static Uint8List _aesEcb(
    Uint8List data,
    String keyText, {
    required bool decrypt,
  }) {
    final cipher = PaddedBlockCipher('AES/ECB/PKCS7');
    cipher.init(
      !decrypt,
      PaddedBlockCipherParameters<CipherParameters?, CipherParameters?>(
        KeyParameter(_aesKeyText(keyText)),
        null,
      ),
    );
    return cipher.process(data);
  }

  static String decryptHost(String encoded) {
    final raw = _aesEcb(
      Uint8List.fromList(base64.decode(_cleanBase64(encoded))),
      md5Hex(domainSecret),
      decrypt: true,
    );
    return utf8.decode(raw, allowMalformed: true);
  }

  static String decryptApi(String encoded, int timestamp) {
    final keyText = md5Hex('$timestamp$tokenSecret');
    final raw = _aesEcb(
      Uint8List.fromList(base64.decode(_cleanBase64(encoded))),
      keyText,
      decrypt: true,
    );
    return utf8.decode(raw, allowMalformed: true);
  }

  static String aesEncryptForTest(String plain, String secret) {
    final raw = _aesEcb(
      Uint8List.fromList(utf8.encode(plain)),
      md5Hex(secret),
      decrypt: false,
    );
    return base64.encode(raw);
  }

  static String _cleanBase64(String value) {
    var text = value
        .replaceAll('\uFEFF', '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '');
    if (text.length % 4 == 2) text += '==';
    if (text.length % 4 == 3) text += '=';
    return text;
  }
}
