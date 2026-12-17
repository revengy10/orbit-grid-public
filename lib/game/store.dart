import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class GameStore {
  Future<Map<String, dynamic>?> read(String id);
  Future<void> write(String id, Map<String, dynamic> data);
}

class LocalGameStore implements GameStore {
  final storage = SharedPreferencesAsync();
  Future<void> writes = Future.value();
  String key(String id) => 'orbit.chart.$id';
  @override
  Future<Map<String, dynamic>?> read(String id) async {
    final text = await storage.getString(key(id));
    if (text == null) return null;
    try {
      final decoded = jsonDecode(text);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> write(String id, Map<String, dynamic> data) {
    final text = jsonEncode(data);
    final operation = writes.then((_) => storage.setString(key(id), text));
    writes = operation.catchError((Object _) {});
    return operation;
  }
}
