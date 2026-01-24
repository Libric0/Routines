// Copyright (C) 2026 Fredrik Konrad <fredrik.konrad@posteo.net>
//
// This file is part of Routines.
//
// Routines is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.
//
// Routines is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License along with Routines. If not, see <https://www.gnu.org/licenses/>.

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:routines/main.dart';
import 'package:routines/models/todo_list.dart';
import 'package:routines/widgets/todo_list_focus_view.dart';

class TodoListFlexView extends StatefulWidget {
  final TodoList todoList;
  final RouteObserver routeObserver;
  const TodoListFlexView(
    TodoList this.todoList,
    RouteObserver this.routeObserver, {
    super.key,
  });

  @override
  State<TodoListFlexView> createState() => _TodoListFlexViewState();
}

class _TodoListFlexViewState extends State<TodoListFlexView> with RouteAware {
  bool inEditMode = false;

  /// When we add a dialog, this stays false so the edit mode does not change.
  bool lastOpenedFromPageRoute = false;
  Future<void> _showNewTaskDialog() async {
    final controller = TextEditingController();
    String? newTaskName = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('New Task'),
        contentPadding: EdgeInsetsGeometry.all(20),
        children: [
          TextField(
            autofocus: true,
            controller: controller,
            onSubmitted: (value) => Navigator.of(context).pop(value),
          ),
          SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              MaterialButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Cancel',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
              MaterialButton(
                onPressed: () => Navigator.of(context).pop(controller.text),
                child: Text('Submit'),
              ),
            ],
          ),
        ],
      ),
    );
    if ((newTaskName ?? '').isNotEmpty) {
      widget.todoList.add(TodoItem(newTaskName!));
      setState(() {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.routeObserver.subscribe(this, ModalRoute.of(context)!);
  }

  @override
  void dispose() {
    widget.routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    super.didPopNext();
    // Reset to Defaults
    if (lastOpenedFromPageRoute) {
      inEditMode = false;
      lastOpenedFromPageRoute = false;
    }

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Theme.of(
            context,
          ).extension<TodoColorTheme>()!.primaryColors[widget.todoList.color]!,
          brightness: Theme.of(context).brightness,
        ),
      ),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).canvasColor,
          title: Text(widget.todoList.title),
          actions: [
            if (kDebugMode)
              IconButton(
                icon: Icon(Icons.print),
                // ignore: avoid_print, I ask for debug mode
                onPressed: () => print(widget.todoList),
              ),
            IconButton(
              onPressed: () => setState(() {
                inEditMode = !inEditMode;
              }),
              icon: Icon(inEditMode ? Icons.check_box_outlined : Icons.edit),
            ),
            IconButton(
              onPressed: () => setState(() {
                widget.todoList.reset();
              }),
              icon: Icon(Icons.restart_alt),
            ),
            IconButton(
              onPressed: widget.todoList.isEmpty
                  ? null
                  : () {
                      lastOpenedFromPageRoute = true;
                      TodoListFocusView.openFocusView(context, widget.todoList);
                    },
              icon: Icon(Icons.center_focus_weak),
            ),
          ],
        ),
        body: SafeArea(child: TodoListListView(widget.todoList, inEditMode)),
        floatingActionButton: FloatingActionButton(
          onPressed: _showNewTaskDialog,
          tooltip: 'New Task',
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

class TodoListListView extends StatefulWidget {
  final TodoList todoList;
  final bool inEditMode;
  const TodoListListView(this.todoList, this.inEditMode, {super.key});

  @override
  State<TodoListListView> createState() => _TodoListListViewState();
}

class _TodoListListViewState extends State<TodoListListView> {
  void _onReorder(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final TodoItem item = widget.todoList.removeAt(oldIndex);
    widget.todoList.insert(newIndex, item);
    setState(() {});
  }

  void deleteItem(int index) {
    // We need all items before because in case of undo we want to reinsert after the last previous item thats still present.
    List<TodoItem> itemsBefore = [];
    for (int i = 0; i < index; i++) {
      itemsBefore.add(widget.todoList[i]);
    }
    TodoItem removed = widget.todoList.removeAt(index);
    bool undone = false;

    void Function(void Function()) widgetSetState = setState;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: Duration(seconds: 2),
        content: StatefulBuilder(
          builder: (context, setState) => Row(
            children: [
              Expanded(
                child: Text(
                  'Removed ${removed.content}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: !undone
                    ? () {
                        setState(() {
                          int newIndex = 0;
                          for (int i = 0; i < widget.todoList.length; i++) {
                            if (itemsBefore.contains(widget.todoList[i])) {
                              newIndex = i + 1;
                            }
                          }
                          widget.todoList.insert(
                            min(widget.todoList.length, newIndex),
                            removed,
                          );
                          undone = true;
                          widgetSetState(() {});
                        });
                      }
                    : null,
                child: Text(
                  'Undo',
                  style: TextStyle(
                    color: !undone
                        ? Theme.of(context).primaryColorLight
                        : Theme.of(context).unselectedWidgetColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ReorderableListView(
      children: [
        for (int index = 0; index < widget.todoList.length; index++)
          Dismissible(
            key: ValueKey(widget.todoList[index]),
            direction: DismissDirection.endToStart,
            onDismissed: (direction) => setState(() {
              deleteItem(index);
            }),
            child: TodoFlexItemWidget(
              index,
              widget.todoList,
              widget.inEditMode,
            ),
          ),
      ],
      onReorder: (oldIndex, newIndex) => _onReorder(oldIndex, newIndex),
    );
  }
}

class TodoFlexItemWidget extends StatefulWidget {
  TodoList todoList;
  int index;
  bool inEditMode;
  TodoFlexItemWidget(this.index, this.todoList, this.inEditMode, {super.key});

  @override
  State<TodoFlexItemWidget> createState() => _TodoFlexItemWidgetState();
}

class _TodoFlexItemWidgetState extends State<TodoFlexItemWidget> {
  void showEditDialog(String content) async {
    TextEditingController controller = TextEditingController(text: content);
    content =
        await showDialog(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text('Edit Task'),
            contentPadding: EdgeInsetsGeometry.all(20),
            children: [
              TextField(
                decoration: InputDecoration(
                  hintText: widget.todoList[widget.index].content,
                ),
                autofocus: true,
                controller: controller,
                onSubmitted: (value) => Navigator.of(context).pop(value),
              ),
              SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  MaterialButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                  MaterialButton(
                    onPressed: () => Navigator.of(context).pop(controller.text),
                    child: Text('Submit'),
                  ),
                ],
              ),
            ],
          ),
        ) ??
        '';
    if (content.isNotEmpty) {
      widget.todoList.setItemContent(widget.index, content);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      child: Container(
        width: double.infinity,
        color: Theme.of(context).canvasColor,
        child: Row(
          mainAxisSize: MainAxisSize.max,
          children: [
            IgnorePointer(
              child: Checkbox(
                value: widget.todoList[widget.index].checked,
                onChanged: (val) => {},
                activeColor: Theme.of(context)
                    .extension<TodoColorTheme>()!
                    .primaryColors[widget.todoList.color],
              ),
            ),
            Expanded(child: Text(widget.todoList[widget.index].content)),
            SizedBox(width: 12),
          ],
        ),
      ),
      onTap: () {
        if (widget.inEditMode) {
          showEditDialog(widget.todoList[widget.index].content);
        } else {
          setState(() {
            widget.todoList.setItemChecked(
              widget.index,
              !widget.todoList[widget.index].checked,
            );
          });
        }
      },
    );
  }
}
