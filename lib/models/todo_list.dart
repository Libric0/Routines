// Copyright (C) 2026 Fredrik Konrad <fredrik.konrad@posteo.net>
//
// This file is part of Routines.
//
// Routines is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.
//
// Routines is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License along with Routines. If not, see <https://www.gnu.org/licenses/>.

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:routines/models/todo_category.dart';

class TodoItem extends HiveObject {
  late String content;
  late bool checked;

  factory TodoItem.fromJson(Map<String, dynamic> json) {
    String content = json['content'] as String? ?? 'Unknown Task';
    bool checked = json['checked'] as bool? ?? false;
    return TodoItem(content, checked: checked);
  }
  TodoItem(this.content, {this.checked = false});

  @override
  String toString() {
    return 'TodoItem[$content, $checked]';
  }

  Map<String, dynamic> toJson({bool includeChecked = false}) {
    return {'content': content, if (includeChecked) 'checked': checked};
  }

  @override
  bool operator ==(Object y) {
    return y is TodoItem && content == y.content;
  }
}

class TodoList extends HiveObject {
  late String _title;
  late String _icon;
  late String _color;
  late List<TodoItem> _items;
  late List<String>? _categories;

  factory TodoList.fromJson(Map<String, dynamic> json) {
    String title = json['title'] as String? ?? '';
    String icon = json['icon'] as String? ?? '';
    String color = json['color'] as String? ?? '';
    List<String> categories = json['categories'] as List<String>? ?? [];
    if (title.isEmpty) {
      title = 'Imported List';
    }

    if (!['r', 'o', 'y', 'g', 't', 'b', 'p'].contains(color)) {
      color = 'r';
    }
    return TodoList(
      title,
      icon,
      color,
      ((json['items'] ?? []) as List<dynamic>)
          .map((e) => TodoItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      categories: categories,
    );
  }
  TodoList(
    String title,
    String icon,
    String color,
    List<TodoItem> items, {
    List<String>? categories,
  }) {
    _title = title;
    _icon = icon;
    _color = color;
    _items = items;
    _categories = categories;
  }

  @override
  String toString() {
    String ret = '[';
    for (int i = 0; i < _items.length; i++) {
      ret = '$ret${_items[i]}, ';
    }
    ret = '$ret]';
    return ret;
  }

  Map<String, dynamic> toJson({
    bool includeCategories = false,
    bool includeChecked = false,
  }) {
    return {
      'title': _title,
      'icon': _icon,
      'color': _color,
      'items': _items
          .map((item) => item.toJson(includeChecked: includeChecked))
          .toList(),
      if (includeCategories) 'categories': _categories,
    };
  }

  int get numCompleted {
    int ret = 0;
    for (int i = 0; i < _items.length; i++) {
      if (_items[i].checked) {
        ret += 1;
      }
    }
    return ret;
  }

  double get completedRatio {
    return _items.isEmpty ? 0 : numCompleted / _items.length;
  }

  String get title => _title;

  set title(String value) {
    _title = value;
    save();
  }

  String get icon => _icon;

  set icon(String value) {
    _icon = value;
    save();
  }

  String get color => _color;

  set color(String value) {
    _color = value;
    save();
  }

  List<TodoItem> get items => _items;

  bool get isEmpty => _items.isEmpty;

  bool get isNotEmpty => _items.isNotEmpty;

  TodoItem removeAt(int index) {
    TodoItem removed = _items.removeAt(index);
    save();
    return removed;
  }

  void insert(int index, TodoItem item) {
    _items.insert(index, item);
    save();
  }

  TodoItem operator [](int index) => _items[index];

  void operator []=(int index, TodoItem value) {
    _items[index] = value;
    save();
  }

  void add(TodoItem value) {
    _items.add(value);
    save();
  }

  int get length => _items.length;

  int indexWhere(bool Function(TodoItem) test, [int start = 0]) =>
      _items.indexWhere(test, start);

  void reset() {
    for (int i = 0; i < _items.length; i++) {
      _items[i].checked = false;
    }
    save();
  }

  void edit({String? title, String? icon, String? color}) {
    if (title != null) {
      _title = title;
    }
    if (icon != null) {
      _icon = icon;
    }
    if (color != null) {
      _color = color;
    }
    save();
  }

  void setItemChecked(int index, bool value) {
    _items[index].checked = value;
    save();
  }

  void setItemContent(int index, String value) {
    _items[index].content = value;
    save();
  }

  List<String> get categories => _categories ?? [];

  void addToCategory(String catName) {
    if (categories.contains(catName)) {
      return;
    }
    Box categoriesBox = Hive.box('categories');
    bool catExists = false;
    for (TodoCategory cat in categoriesBox.values) {
      if (cat.name == catName) {
        catExists = true;
        break;
      }
    }
    if (!catExists) {
      categoriesBox.add(TodoCategory(name: catName));
    }
    _categories ??= [];
    _categories!.add(catName);
    save();
  }
}
