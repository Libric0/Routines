import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:reorderable_grid_view/reorderable_grid_view.dart';
import 'package:routines/main.dart';
import 'package:routines/models/todo_category.dart';
import 'package:routines/models/todo_list.dart';
import 'package:routines/widgets/lists_overview.dart';
import 'package:routines/widgets/main_menu.dart';
import 'package:routines/widgets/todo_list_flex_view.dart';
import 'package:routines/widgets/todo_list_focus_view.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

class CategoryOverview extends StatefulWidget {
  final RouteObserver routeObserver;
  final Future<void> Function(BuildContext, {TodoList? existingList}) editList;
  final Future<void> Function(TodoList toRemove) removeList;
  final Future<void> Function(TodoList toSave) saveList;
  CategoryOverview(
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
    return ValueListenableBuilder(
      valueListenable: Hive.box<TodoCategory>('categories').listenable(),
      builder: (context, categoriesBox, child) {
        return ReorderableGridView.count(
          dragWidgetBuilderV2: DragWidgetBuilderV2(
            isScreenshotDragWidget: false,
            builder: (index, child, screenshot) => child,
          ),
          onReorder: (oldIndex, newIndex) {},
          crossAxisCount: (MediaQuery.of(context).size.width / 200).floor(),
          childAspectRatio: 1.3,
          children: [
            for (int i = 0; i < categoriesBox.length; i++)
              ColorfulGridTile(
                color: Theme.of(context)
                    .extension<TodoColorTheme>()!
                    .primaryColors[categoriesBox.getAt(i)!.color]!,
                icon: categoriesBox.getAt(i)!.icon,
                label: categoriesBox.getAt(i)!.name,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => Scaffold(
                        appBar: AppBar(
                          title: Text(categoriesBox.getAt(i)!.name),
                        ),
                        body: CategoryView(
                          categoriesBox.getAt(i)!,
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
                key: ValueKey(categoriesBox.getAt(i)),
              ),
          ],
        );
      },
    );
  }
}

class CategoryView extends StatefulWidget {
  TodoCategory category;
  final RouteObserver routeObserver;
  final Future<void> Function(BuildContext, {TodoList? existingList}) editList;
  final Future<void> Function(TodoList toRemove) removeList;
  final Future<void> Function(TodoList toSave) saveList;
  CategoryView(
    this.category,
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
    return ValueListenableBuilder(
      valueListenable: Hive.box<TodoList>('routines').listenable(),
      builder: (context, allTodoLists, child) {
        List<TodoList> todoListsToRender = [];
        for (String uuid in widget.category.todoLists) {
          TodoList? listWithUuid;
          for (TodoList tl in allTodoLists.values) {
            if (tl.uuid == uuid) {
              listWithUuid = tl;
              break;
            }
          }
          if (listWithUuid == null) {
            if (kDebugMode) {
              print(
                'Category ${widget.category} has a Todolist with uuid $uuid, but there is no such list!',
              );
            }
          } else {
            todoListsToRender.add(listWithUuid);
          }
        }
        return GridView.count(
          crossAxisCount: (MediaQuery.of(context).size.width / 200).floor(),
          childAspectRatio: 1.3,
          children: widget.category.todoLists
              .map(
                (uuid) => ListsOverviewGridTile(
                  allTodoLists.values.firstWhere((td) => td.uuid == uuid),
                  widget.routeObserver,
                  widget.editList,
                  widget.removeList,
                  widget.saveList,
                ),
              )
              .toList(),
        );
      },
    );
  }
}
