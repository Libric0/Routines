// Copyright (C) 2026 Fredrik Konrad <fredrik.konrad@posteo.net>
//
// This file is part of Routines.
//
// Routines is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.
//
// Routines is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License along with Routines. If not, see <https://www.gnu.org/licenses/>.

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:routines/hive/hive_registrar.g.dart';
import 'package:routines/models/todo_list.dart';
import 'package:routines/widgets/main_menu.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

void main() async {
  await Hive.initFlutter();
  Hive.registerAdapters();

  Box routinesBox = await Hive.openBox('routines');

  List<TodoList> todoLists = [
    for (dynamic key in routinesBox.keys) routinesBox.get(key),
  ];

  Box categoriesBox = await Hive.openBox('categories');
  runApp(MyApp(todoLists));
}

@immutable
class TodoColorTheme extends ThemeExtension<TodoColorTheme> {
  final Map<String, Color> primaryColors;
  final Map<String, Color> accentColors;
  final Map<String, Color> backgroundColors;

  const TodoColorTheme({
    required this.primaryColors,
    required this.accentColors,
    required this.backgroundColors,
  });

  @override
  TodoColorTheme copyWith({
    Map<String, Color>? primaryColors,
    Map<String, Color>? accentColors,
    Map<String, Color>? backgroundColors,
  }) {
    return TodoColorTheme(
      primaryColors: primaryColors ?? this.primaryColors,
      accentColors: accentColors ?? this.accentColors,
      backgroundColors: backgroundColors ?? this.backgroundColors,
    );
  }

  @override
  TodoColorTheme lerp(ThemeExtension<TodoColorTheme>? other, double t) {
    if (other is! TodoColorTheme) return this;

    Map<String, Color> lerpMap(Map<String, Color> a, Map<String, Color> b) {
      return {
        for (final key in a.keys)
          if (b.containsKey(key)) key: Color.lerp(a[key], b[key], t)!,
      };
    }

    return TodoColorTheme(
      primaryColors: lerpMap(primaryColors, other.primaryColors),
      accentColors: lerpMap(accentColors, other.accentColors),
      backgroundColors: lerpMap(backgroundColors, other.backgroundColors),
    );
  }
}

class MyApp extends StatelessWidget {
  List<TodoList> todoLists;
  MyApp(this.todoLists, {super.key});
  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    final RouteObserver<ModalRoute<void>> routeObserver =
        RouteObserver<ModalRoute<void>>();
    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final lightScheme =
            lightDynamic ?? ColorScheme.fromSeed(seedColor: Colors.redAccent);
        final darkScheme =
            (darkDynamic ??
                    ColorScheme.fromSeed(
                      seedColor: Colors.redAccent,
                      brightness: Brightness.dark,
                    ))
                .copyWith(brightness: Brightness.dark);
        TodoColorTheme todoColorTheme = TodoColorTheme(
          primaryColors: {
            'r': Colors.redAccent,
            'o': Colors.orange,
            'y': Colors.amber,
            'g': Colors.green,
            't': Colors.teal,
            'b': Colors.blue,
            'p': Colors.purple,
          },
          accentColors: const {
            'r': Colors.redAccent,
            'o': Colors.orange,
            'y': Colors.amber,
            'g': Colors.green,
            't': Colors.teal,
            'b': Colors.blue,
            'p': Colors.purple,
          },
          backgroundColors: const {
            'r': Colors.redAccent,
            'o': Colors.orange,
            'y': Colors.amber,
            'g': Colors.green,
            't': Colors.teal,
            'b': Colors.blue,
            'p': Colors.purple,
          },
        );
        return MaterialApp(
          themeMode: ThemeMode.system,
          navigatorObservers: [routeObserver],
          title: 'Flutter Demo',
          theme: ThemeData(
            textTheme: TextTheme(bodyMedium: TextStyle(fontSize: 18)),
            colorScheme: lightScheme,
            useMaterial3: true,
            extensions: [todoColorTheme],
          ),
          darkTheme: ThemeData(
            textTheme: TextTheme(bodyMedium: TextStyle(fontSize: 18)),
            colorScheme: darkScheme,
            useMaterial3: true,
            extensions: [todoColorTheme],
          ),
          home: MainMenu(todoLists, routeObserver),
        );
      },
    );
  }
}
