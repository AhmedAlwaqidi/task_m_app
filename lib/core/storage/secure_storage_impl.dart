import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'secure_storage.dart';

/// [SecureStorage] backed by [FlutterSecureStorage].
final class FlutterSecureStorageImpl implements SecureStorage {
  const FlutterSecureStorageImpl({FlutterSecureStorage? storage})
    : _storage = storage;

  final FlutterSecureStorage? _storage;

  FlutterSecureStorage get _instance =>
      _storage ?? const FlutterSecureStorage();

  @override
  Future<void> write(String key, String value) =>
      _instance.write(key: key, value: value);

  @override
  Future<String?> read(String key) => _instance.read(key: key);

  @override
  Future<void> delete(String key) => _instance.delete(key: key);
}
