import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:routines/models/todo_list.dart';
import 'package:uuid/uuid.dart';

class TodoCategory extends HiveObject {
  late String _name;
  late String _color;
  late String _icon;
  late String _uuid;
  late List<String> _todoLists;

  TodoCategory({
    required String name,
    String color = 'r',
    String icon = '🗃️',
    String? uuid,
    List<String>? todoLists,
  }) {
    _name = name;
    _color = color;
    _icon = icon;
    _uuid = uuid ?? Uuid().v4();
    _todoLists = todoLists ?? [];
  }

  Map<String, dynamic> toJson() {
    return {'name': _name, 'color': _color, 'icon': _icon};
  }

  /// Generates a Todo Category from a Json. The output is a List Containing
  /// - A todo category
  /// - A list of TodoList objects that are in this category
  List<dynamic> fromJson(Map<String, dynamic> json) {
    String name = json['name'] as String? ?? 'Unknown Category';
    String color = json['color'] as String? ?? 'b';
    String icon = json['icon'] as String? ?? '🗃️';
    List<TodoList> todoLists = ((json['todoLists'] as List<dynamic>?) ?? [])
        .map((e) => TodoList.fromJson(e))
        .toList();
    List<String> todoListUuids = todoLists.map((e) => e.uuid).toList();
    return [
      TodoCategory(
        name: name,
        color: color,
        icon: icon,
        todoLists: todoListUuids,
      ),
      todoLists,
    ];
  }

  String get name => _name;
  String get color => _color;
  String get icon => _icon;
  String get uuid => _uuid;
  List<String> get todoLists => _todoLists;

  set name(String value) {
    _name = value;
    save();
  }

  set color(String value) {
    _color = value;
    save();
  }

  set icon(String value) {
    _icon = value;
    save();
  }

  void add(String uuid) {
    _todoLists.add(uuid);
    save();
  }

  void remove(String uuid) {
    _todoLists.remove(uuid);
  }

  void removeAt(int index) {
    _todoLists.removeAt(index);
  }

  void insert(int index, String uuid) {
    _todoLists.insert(index, uuid);
  }
}
