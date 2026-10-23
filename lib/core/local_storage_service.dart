import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  LocalStorageService._() {
    _init();
  }

  static final LocalStorageService instance = LocalStorageService._();

  SharedPreferences? _prefs;
  final _initCompleter = Completer<void>();

  Future<void> get ready => _initCompleter.future;

  // Map of keys to list of active controllers
  final _controllers = <String, List<StreamController<List<Map<String, dynamic>>>>>{};

  Future<void> _init() async {
    _prefs = await SharedPreferences.getInstance();
    _initCompleter.complete();
  }

  List<Map<String, dynamic>> getItems(String key) {
    if (_prefs == null) return [];
    final jsonStr = _prefs!.getString(key);
    if (jsonStr == null) return [];
    try {
      final list = json.decode(jsonStr) as List;
      return list.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveItems(String key, List<Map<String, dynamic>> items) async {
    await ready;
    await _prefs!.setString(key, json.encode(items));
    final list = _controllers[key];
    if (list != null) {
      for (final controller in list) {
        if (!controller.isClosed) {
          controller.add(items);
        }
      }
    }
  }

  Stream<List<Map<String, dynamic>>> watch(String key) {
    late StreamController<List<Map<String, dynamic>>> controller;
    controller = StreamController<List<Map<String, dynamic>>>.broadcast(
      onListen: () {
        if (_prefs != null) {
          final items = getItems(key);
          Future.microtask(() {
            if (!controller.isClosed) {
              controller.add(items);
            }
          });
        } else {
          Future.microtask(() {
            if (!controller.isClosed) {
              controller.add([]);
            }
          });
          ready.then((_) {
            if (!controller.isClosed) {
              controller.add(getItems(key));
            }
          });
        }
      },
    );

    _controllers.putIfAbsent(key, () => []).add(controller);

    controller.onCancel = () {
      _controllers[key]?.remove(controller);
    };

    return controller.stream;
  }

  Future<void> insert(String key, Map<String, dynamic> item) async {
    await ready;
    final items = getItems(key);
    items.add(item);
    await saveItems(key, items);
  }

  Future<void> update(String key, String id, Map<String, dynamic> changes) async {
    await ready;
    final items = getItems(key);
    final idx = items.indexWhere((item) => item['id'] == id);
    if (idx != -1) {
      items[idx] = {...items[idx], ...changes};
      await saveItems(key, items);
    }
  }

  Future<void> delete(String key, String id) async {
    await ready;
    final items = getItems(key);
    items.removeWhere((item) => item['id'] == id);
    await saveItems(key, items);
  }

  Future<void> clearAll() async {
    await ready;
    for (final key in [
      'calendar_events',
      'tasks',
      'shopping_items',
      'expenses',
      'bills',
      'bill_payments',
      'moments',
      'whiteboards'
    ]) {
      await _prefs!.remove(key);
      final list = _controllers[key];
      if (list != null) {
        for (final controller in list) {
          if (!controller.isClosed) {
            controller.add([]);
          }
        }
      }
    }
  }
}
