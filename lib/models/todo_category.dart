import 'package:hive_ce_flutter/hive_ce_flutter.dart';

class TodoCategory extends HiveObject {
  late String _name;
  late String _color;
  late String _icon;
  TodoCategory({
    required String name,
    String color = 'r',
    String icon = '🗃️',
  }) {
    _name = name;
    _color = color;
    _icon = icon;
  }

  String get name => _name;
  String get color => _color;
  String get icon => _icon;

  void set name(String value) {
    _name = value;
    save();
  }

  void set color(String value) {
    _color = value;
    save();
  }

  void set icon(String value) {
    _icon = value;
    save();
  }

  Map<String, dynamic> toJson() {
    return {'name': _name, 'color': _color, 'icon': _icon};
  }

  TodoCategory fromJson(Map<String, dynamic> json) {
    String name = json['name'] as String? ?? 'Unknown Category';
    String color = json['color'] as String? ?? 'b';
    String icon = json['icon'] as String? ?? '🗃️';
    return TodoCategory(name: name, color: color, icon: icon);
  }
}
