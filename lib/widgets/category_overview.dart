import 'dart:math';

import 'package:flutter/material.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:reorderable_grid_view/reorderable_grid_view.dart';
import 'package:routines/main.dart';
import 'package:routines/models/todo_category.dart';
import 'package:routines/models/todo_list.dart';
import 'package:routines/widgets/lists_overview.dart';
import 'package:routines/widgets/main_menu.dart';
import 'package:routines/widgets/todo_list_flex_view.dart';
import 'package:routines/widgets/todo_list_focus_view.dart';

class CategoryOverview extends StatefulWidget {
  List<TodoList> todoLists;
  final RouteObserver routeObserver;
  final Future<void> Function(BuildContext, {TodoList? existingList}) editList;
  final Future<void> Function(TodoList toRemove) removeList;
  final Future<void> Function(TodoList toSave) saveList;
  CategoryOverview(
    this.todoLists,
    this.routeObserver,
    this.editList,
    this.removeList,
    this.saveList, {
    super.key,
  });

  @override
  State<CategoryOverview> createState() => _CategoryOverviewState();
}

class _CategoryOverviewState extends State<CategoryOverview> {
  @override
  Widget build(BuildContext context) {
    Box categoriesBox = Hive.box('categories');
    List<TodoCategory> categories = [
      for (dynamic key in categoriesBox.keys) categoriesBox.get(key),
    ];
    widget.todoLists[0].addToCategory('testcat');
    for (int i = 0; i < widget.todoLists.length; i++) {
      print('$i: ${widget.todoLists[i].categories}');
    }
    return ReorderableGridView.count(
      dragWidgetBuilderV2: DragWidgetBuilderV2(
        isScreenshotDragWidget: false,
        builder: (index, child, screenshot) => child,
      ),
      onReorder: (oldIndex, newIndex) {},
      crossAxisCount: (MediaQuery.of(context).size.width / 200).floor(),
      childAspectRatio: 1.3,
      children: [
        for (int i = 0; i < categories.length; i++)
          ColorfulGridTile(
            color: Theme.of(
              context,
            ).extension<TodoColorTheme>()!.primaryColors[categories[i].color]!,
            icon: categories[i].icon,
            label: categories[i].name,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => Scaffold(
                    appBar: AppBar(title: Text(categories[i].name)),
                    body: CategoryView(
                      categories[i],
                      widget.todoLists,
                      [
                        for (int j = 0; j < widget.todoLists.length; j++)
                          if (widget.todoLists[j].categories.contains(
                            categories[i].name,
                          ))
                            j,
                      ],
                      widget.routeObserver,
                      widget.editList,
                      widget.removeList,
                      widget.saveList,
                    ),
                  ),
                ),
              );
            },
            popupMenuItems: [],
            key: ValueKey(categories[i]),
          ),
      ],
    );
  }
}

class CategoryView extends StatefulWidget {
  TodoCategory category;
  List<TodoList> allTodoLists;
  List<int> todoListIndInCategory;
  final RouteObserver routeObserver;
  final Future<void> Function(BuildContext, {TodoList? existingList}) editList;
  final Future<void> Function(TodoList toRemove) removeList;
  final Future<void> Function(TodoList toSave) saveList;
  CategoryView(
    this.category,
    this.allTodoLists,
    this.todoListIndInCategory,
    this.routeObserver,
    this.editList,
    this.removeList,
    this.saveList, {
    super.key,
  });

  @override
  State<CategoryView> createState() => _CategoryViewState();
}

class _CategoryViewState extends State<CategoryView> {
  @override
  Widget build(BuildContext context) {
    print(widget.todoListIndInCategory);
    return GridView.count(
      crossAxisCount: (MediaQuery.of(context).size.width / 200).floor(),
      childAspectRatio: 1.3,
      children: [
        for (int i = 0; i < widget.todoListIndInCategory.length; i++)
          ListsOverviewGridTile(
            widget.allTodoLists[widget.todoListIndInCategory[i]],
            widget.routeObserver,
            widget.editList,
            widget.removeList,
            widget.saveList,
          ),
      ],
    );
  }
}
