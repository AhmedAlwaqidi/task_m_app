import 'secure_storage.dart';

/// Manages the API auth token with an in-memory cache over [SecureStorage].
final class TokenStore {
  TokenStore(SecureStorage storage) : _storage = storage;

  static const _tokenKey = 'api_token';

  final SecureStorage _storage;
  String? _cached;

  Future<String?> getToken() async {
    if (_cached != null) return _cached;
    final value = await _storage.read(_tokenKey);
    _cached = value;
    return value;
  }

  Future<void> setToken(String token) async {
    _cached = token;
    await _storage.write(_tokenKey, token);
  }

  Future<void> clear() async {
    _cached = null;
    await _storage.delete(_tokenKey);
  }
}
