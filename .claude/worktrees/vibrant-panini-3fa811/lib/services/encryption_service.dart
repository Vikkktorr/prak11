import 'package:encrypt/encrypt.dart';

class EncryptionService {
  // Симметричный ключ AES-256 (32 байта). В учебном проекте хранится в коде.
  static final Key _key = Key.fromUtf8('my_super_secret_key_for_chat_32b');
  static final Encrypter _encrypter =
      Encrypter(AES(_key, mode: AESMode.cbc, padding: 'PKCS7'));

  /// Возвращает строку формата "iv_base64:cipher_base64".
  static String encryptText(String plainText) {
    final iv = IV.fromSecureRandom(16);
    final encrypted = _encrypter.encrypt(plainText, iv: iv);
    return '${iv.base64}:${encrypted.base64}';
  }

  static String decryptText(String payload) {
    try {
      final parts = payload.split(':');
      if (parts.length != 2) return '[ошибка расшифровки]';
      final iv = IV.fromBase64(parts[0]);
      final encrypted = Encrypted.fromBase64(parts[1]);
      return _encrypter.decrypt(encrypted, iv: iv);
    } catch (_) {
      return '[ошибка расшифровки]';
    }
  }
}
