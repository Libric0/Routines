import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:reorderable_grid_view/reorderable_grid_view.dart';
import 'package:routines/main.dart';
import 'package:routines/models/todo_list.dart';
import 'package:routines/widgets/main_menu.dart';
import 'package:routines/widgets/todo_list_flex_view.dart';
import 'package:routines/widgets/todo_list_focus_view.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

class ListsOverview extends StatefulWidget {
  final RouteObserver routeObserver;
  final Future<void> Function(BuildContext, {TodoList? existingList}) editList;
  final Future<void> Function(TodoList toRemove) removeList;
  final Future<void> Function(TodoList toSave) saveList;

  const ListsOverview(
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
    return ValueListenableBuilder(
      valueListenable: Hive.box<TodoList>('routines').listenable(),
      builder: (context, routinesBox, child) {
        return ReorderableGridView.count(
          dragWidgetBuilderV2: DragWidgetBuilderV2(
            isScreenshotDragWidget: false,
            builder: (index, child, screenshot) => AnimatedSize(
              duration: Duration(milliseconds: 50),
              child: ColorFiltered(
                colorFilter: ColorFilter.matrix(<double>[
                  .8,
                  .2,
                  .2,
                  0,
                  0.1,
                  .2,
                  .8,
                  .2,
                  0,
                  0.1,
                  .2,
                  .2,
                  .8,
                  0,
                  0.1,
                  0,
                  0,
                  0,
                  .9,
                  0,
                ]),
                child: child,
              ),
            ),
          ),
          crossAxisCount: (MediaQuery.of(context).size.width / 200).floor(),
          childAspectRatio: 1.3,
          onReorder: (oldIndex, newIndex) {
            if (oldIndex == newIndex) return;
            int start = min(oldIndex, newIndex);
            int end = 1 + max(oldIndex, newIndex);
            List<TodoList> routinesList = routinesBox.values.toList();
            // First reorder in the list in memory
            TodoList movedRoutine = routinesList.removeAt(oldIndex);
            routinesList.insert(newIndex, movedRoutine);
            // Now reorder inside the hive box
            // Gives me a mapping [listIndex -> boxkey]
            List<dynamic> boxKeys = routinesBox.keys.toList();
            List<int> changedIndices = List<int>.generate(
              (oldIndex - newIndex).abs() +
                  1, // Adding 1 because (2,3,4,5) needs 4 changes but 5-2=3
              (int index) => start + index,
            );
            List<dynamic> changedKeys = changedIndices
                .map((e) => boxKeys[e])
                .toList();
            routinesBox.deleteAll(changedKeys);

            routinesBox.putAll(
              Map.fromIterables(changedKeys, routinesList.getRange(start, end)),
            );
          },
          children: [
            for (int i = 0; i < routinesBox.length; i++)
              ListsOverviewGridTile(
                routinesBox.getAt(i)!,
                widget.routeObserver,
                widget.editList,
                widget.removeList,
                widget.saveList,
                key: ValueKey(routinesBox.getAt(i)!.uuid),
              ),
          ],
        );
      },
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
