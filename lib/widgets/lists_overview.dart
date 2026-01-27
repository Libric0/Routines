import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:reorderable_grid_view/reorderable_grid_view.dart';
import 'package:routines/main.dart';
import 'package:routines/models/todo_category.dart';
import 'package:routines/models/todo_list.dart';
import 'package:routines/widgets/main_menu.dart';
import 'package:routines/widgets/todo_list_flex_view.dart';
import 'package:routines/widgets/todo_list_focus_view.dart';

class ListsOverview extends StatefulWidget {
  final List<TodoList> todoLists;
  final RouteObserver routeObserver;
  final Future<void> Function(BuildContext, {TodoList? existingList}) editList;
  final Future<void> Function(TodoList toRemove) removeList;
  final Future<void> Function(TodoList toSave) saveList;

  const ListsOverview(
    this.todoLists,
    this.routeObserver,
    this.editList,
    this.removeList,
    this.saveList, {
    super.key,
  });

  @override
  State<ListsOverview> createState() => _ListsOverviewState();
}

class _ListsOverviewState extends State<ListsOverview> {
  @override
  Widget build(BuildContext context) {
    return ReorderableGridView.count(
      dragWidgetBuilderV2: DragWidgetBuilderV2(
        isScreenshotDragWidget: false,
        builder: (index, child, screenshot) => child,
      ),
      crossAxisCount: (MediaQuery.of(context).size.width / 200).floor(),
      childAspectRatio: 1.3,
      onReorder: (oldIndex, newIndex) {
        // First reorder in the list in memory
        TodoList objectAtOld = widget.todoLists.removeAt(oldIndex);
        // Now reorder inside the hive box
        widget.todoLists.insert(newIndex, objectAtOld);
        Box box = Hive.box('routines');
        // Gives me a mapping [listIndex -> boxkey]
        List<dynamic> boxKeys = box.keys.toList();
        for (
          int i = min(oldIndex, newIndex);
          i <= max(oldIndex, newIndex);
          i++
        ) {
          box.delete(boxKeys[i]);
        }
        for (
          int i = min(oldIndex, newIndex);
          i <= max(oldIndex, newIndex);
          i++
        ) {
          box.put(boxKeys[i], widget.todoLists[i]);
        }
        setState(() {});
      },
      children: [
        for (int i = 0; i < widget.todoLists.length; i++)
          ListsOverviewGridTile(
            widget.todoLists[i],
            widget.routeObserver,
            widget.editList,
            widget.removeList,
            widget.saveList,
            key: ValueKey(widget.todoLists[i]),
          ),
      ],
    );
  }
}

class ListsOverviewGridTile extends StatefulWidget {
  TodoList todoList;
  RouteObserver routeObserver;
  Future<void> Function(BuildContext, {TodoList? existingList}) editList;
  Future<void> Function(TodoList toRemove) removeList;
  Future<void> Function(TodoList toSave) saveList;
  ListsOverviewGridTile(
    this.todoList,
    this.routeObserver,
    this.editList,
    this.removeList,
    this.saveList, {
    super.key,
  });

  @override
  State<ListsOverviewGridTile> createState() => _ListsOverviewGridTileState();
}

class _ListsOverviewGridTileState extends State<ListsOverviewGridTile> {
  @override
  Widget build(BuildContext context) {
    return ColorfulGridTile(
      icon: widget.todoList.icon,
      color: Theme.of(
        context,
      ).extension<TodoColorTheme>()!.primaryColors[widget.todoList.color]!,
      label: widget.todoList.title,
      completedRatio: widget.todoList.completedRatio,
      popupMenuItems: [
        PopupMenuItem(
          child: Row(
            children: [
              Icon(Icons.center_focus_weak),
              SizedBox(width: 6),
              Text('Open Focus View'),
            ],
          ),
          onTap: () => setState(() {
            TodoListFocusView.openFocusView(context, widget.todoList);
          }),
        ),
        PopupMenuItem(
          child: Row(
            children: [
              Icon(Icons.restart_alt),
              SizedBox(width: 6),
              Text('Reset'),
            ],
          ),
          onTap: () => setState(() {
            widget.todoList.reset();
          }),
        ),
        PopupMenuItem(
          child: Row(
            children: [Icon(Icons.edit), SizedBox(width: 6), Text('Edit')],
          ),
          onTap: () => setState(() {
            widget.editList(context, existingList: widget.todoList);
          }),
        ),
        PopupMenuItem(
          child: Row(
            children: [Icon(Icons.delete), SizedBox(width: 6), Text('Remove')],
          ),
          onTap: () => setState(() {
            widget.removeList(widget.todoList);
          }),
        ),
        PopupMenuItem(
          child: Row(
            children: [Icon(Icons.save_as), SizedBox(width: 6), Text('Export')],
          ),
          onTap: () => widget.saveList(widget.todoList),
        ),
      ],
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) =>
                TodoListFlexView(widget.todoList, widget.routeObserver),
          ),
        );
      },
    );
  }
}
