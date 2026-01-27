// Copyright (C) 2026 Fredrik Konrad <fredrik.konrad@posteo.net>
//
// This file is part of Routines.
//
// Routines is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.
//
// Routines is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License along with Routines. If not, see <https://www.gnu.org/licenses/>.

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:emoji_selector/emoji_selector.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:reorderable_grid_view/reorderable_grid_view.dart';
import 'package:routines/main.dart';
import 'package:routines/models/todo_list.dart';
import 'package:routines/widgets/todo_list_flex_view.dart';
import 'package:routines/widgets/todo_list_focus_view.dart';

class ListsOverview extends StatefulWidget {
  List<TodoList> todoLists;
  RouteObserver routeObserver;
  ListsOverview(this.todoLists, this.routeObserver, {super.key});

  @override
  State<ListsOverview> createState() => _ListsOverviewState();
}

class _ListsOverviewState extends State<ListsOverview> with RouteAware {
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
    setState(() {});
  }

  Future<void> removeList(TodoList toRemove) async {
    bool shouldRemove =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Are you sure?'),
            content: Text('Are you sure you want to remove ${toRemove.title}?'),
            actions: [
              MaterialButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(
                  'Yes, Remove',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text('No, Keep'),
              ),
            ],
          ),
        ) ??
        false;
    if (shouldRemove) {
      toRemove.delete();
      widget.todoLists.remove(toRemove);
    }
  }

  Future<void> loadLists() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Pick .rc or .rr file',
      type: FileType.custom,
      allowedExtensions: ['rc', 'rr'],
    );

    if (result == null || result.files.isEmpty) {
      return;
    }
    try {
      Uint8List? bytes = result.files.first.bytes;

      String jsonString;

      if (bytes != null) {
        jsonString = utf8.decode(bytes);
      } else if (result.files.first.path != null) {
        jsonString = await File(
          result.files.first.path!,
        ).readAsString(encoding: utf8);
      } else {
        throw Exception('No valid file data found');
      }

      dynamic jsonData = jsonDecode(jsonString);
      Box box = Hive.box('routines');
      if (jsonData is List) {
        List<TodoList> lists = jsonData
            .map((e) => TodoList.fromJson(e as Map<String, dynamic>))
            .toList();
        widget.todoLists.addAll(lists);
        for (int i = 0; i < lists.length; i++) {
          box.add(lists[i]);
        }
        setState(() {});
      } else if (jsonData is Map<String, dynamic>) {
        TodoList list = TodoList.fromJson(jsonData);
        box.add(list);
        widget.todoLists.add(list);
        setState(() {});
      } else {
        throw Exception('Unexpected JSON format');
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load file $e')));
    }
  }

  Future<void> saveLists() async {
    List<Map<String, dynamic>> todoListsJson = widget.todoLists
        .map((todoList) => todoList.toJson())
        .toList();
    String jsonString = jsonEncode(todoListsJson);
    Uint8List jsonBytes = utf8.encode(jsonString);
    try {
      String? filePath = await FilePicker.platform.saveFile(
        bytes: jsonBytes,
        dialogTitle: 'Save Routines',
        fileName: 'routines.rc',
        type: FileType.custom,
        allowedExtensions: ['rc'],
      );
      if (filePath == null) {
        // cancelled
        return;
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Routine Collection saved!')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saving Routine Collection failed.')),
      );
    }
  }

  Future<void> saveList(TodoList list) async {
    Map<String, dynamic> todoListJson = list.toJson();
    String jsonString = jsonEncode(todoListJson);
    Uint8List jsonBytes = utf8.encode(jsonString);
    try {
      String? filePath = await FilePicker.platform.saveFile(
        bytes: jsonBytes,
        dialogTitle: 'Save Routine',
        fileName: 'routine.rr',
        type: FileType.custom,
        allowedExtensions: ['rr'],
      );
      if (filePath == null) {
        // cancelled
        return;
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Routine saved!')));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saving Routine failed.')));
    }
  }

  Future<void> editList(BuildContext context, {TodoList? existingList}) async {
    String title = '';
    String icon = '📋';
    String color = 'r';
    if (existingList != null) {
      title = existingList.title;
      icon = existingList.icon;
      color = existingList.color;
    }

    final titleController = TextEditingController(text: title);

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Edit Todo'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<Color?>(
                    tween: ColorTween(
                      begin: Theme.of(
                        context,
                      ).extension<TodoColorTheme>()!.primaryColors[color]!,
                      end: Theme.of(
                        context,
                      ).extension<TodoColorTheme>()!.primaryColors[color]!,
                    ),
                    duration: Duration(milliseconds: 400),
                    curve: Curves.ease,
                    builder: (context, bgc, _) => ElevatedButton(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          builder: (context) => SizedBox(
                            height: 360,
                            child: EmojiSelector(
                              onSelected: (emoji) {
                                setState(() => icon = emoji.char);
                                Navigator.of(context).pop();
                              },
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        shape: CircleBorder(),
                        backgroundColor: bgc,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(icon, style: TextStyle(fontSize: 40)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  RadioGroup<String>(
                    groupValue: color,
                    onChanged: (value) => {
                      setState(() {
                        color = value!;
                      }),
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: Theme.of(context)
                          .extension<TodoColorTheme>()!
                          .primaryColors
                          .keys
                          .map<Widget>(
                            (s) => SizedBox(
                              width: 20,
                              child: Radio(
                                activeColor: Theme.of(context)
                                    .extension<TodoColorTheme>()!
                                    .primaryColors[s]!,
                                value: s,
                                side: BorderSide(
                                  color: Theme.of(context)
                                      .extension<TodoColorTheme>()!
                                      .primaryColors[s]!,
                                  width: 2,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Title'),
                    onChanged: (value) {
                      setState(() {});
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: titleController.text.isEmpty
                      ? null
                      : () {
                          title = titleController.text;

                          Navigator.pop(context);
                        },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
    if (title.isNotEmpty) {
      if (existingList == null) {
        TodoList newList = TodoList(title, icon, color, []);
        widget.todoLists.add(newList);
        Box hiveBox = Hive.box('routines');
        hiveBox.add(newList);
      } else {
        existingList.edit(title: title, icon: icon, color: color);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => editList(context),
        child: Icon(Icons.add),
      ),
      appBar: AppBar(
        title: Text('Select a Routine'),
        actions: [
          PopupMenuButton(
            itemBuilder: (context) => [
              PopupMenuItem(
                onTap: saveLists,
                child: Row(
                  children: [
                    Icon(Icons.save_as),
                    SizedBox(width: 6),
                    Text('Export all'),
                  ],
                ),
              ),
              PopupMenuItem(
                onTap: loadLists,
                child: Row(
                  children: [
                    Icon(Icons.download),
                    SizedBox(width: 6),
                    Text('Import Lists'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: ReorderableGridView.count(
          dragWidgetBuilderV2: DragWidgetBuilderV2(
            isScreenshotDragWidget: false,
            builder: (index, child, screenshot) => child,
          ),
          crossAxisCount: (MediaQuery.of(context).size.width / 200).floor(),
          childAspectRatio: 1.3,
          onReorder: (oldIndex, newIndex) {
            TodoList objectAtOld = widget.todoLists.removeAt(oldIndex);
            widget.todoLists.insert(newIndex, objectAtOld);
            Box box = Hive.box('routines');
            // Gives me a mapping [listIndex -> boxkey]
            List<dynamic> boxKeys = box.keys.toList();
            print(boxKeys);
            for (
              int i = min(oldIndex, newIndex);
              i <= max(oldIndex, newIndex);
              i++
            ) {
              box.delete(boxKeys[i]);
            }
            print(boxKeys);
            for (
              int i = min(oldIndex, newIndex);
              i <= max(oldIndex, newIndex);
              i++
            ) {
              box.put(boxKeys[i], widget.todoLists[i]);
            }
            print(box.keys.toList());
            setState(() {});
          },
          children: [
            for (int i = 0; i < widget.todoLists.length; i++)
              ListsOverviewGridTile(
                widget.todoLists[i],
                widget.routeObserver,
                editList,
                removeList,
                saveList,
                key: ValueKey(widget.todoLists[i]),
              ),
          ],
        ),
      ),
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
    return LimitedBox(
      maxHeight: 50,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Stack(
          children: [
            Material(
              borderRadius: BorderRadiusGeometry.circular(20),
              clipBehavior: Clip.antiAlias,
              elevation: 5,
              child: InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => TodoListFlexView(
                        widget.todoList,
                        widget.routeObserver,
                      ),
                    ),
                  );
                },
                child: Ink(
                  color: Theme.of(context)
                      .extension<TodoColorTheme>()!
                      .primaryColors[widget.todoList.color],
                  child: Column(
                    children: [
                      Expanded(
                        child: Center(
                          child: Text(
                            widget.todoList.icon,
                            style: TextStyle(fontSize: 50),
                          ),
                        ),
                      ),
                      Ink(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: HSLColor.fromColor(Theme.of(context).cardColor)
                              .withLightness(
                                min(
                                  HSLColor.fromColor(
                                        Theme.of(context).cardColor,
                                      ).lightness *
                                      1.3,
                                  1.0,
                                ),
                              )
                              .toColor(),
                          boxShadow: [
                            BoxShadow(
                              offset: Offset(0, 0),
                              blurRadius: 5,
                              color: Theme.of(
                                context,
                              ).shadowColor.withAlpha(200),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween<double>(
                                    begin: 0.0,
                                    end: widget.todoList.completedRatio,
                                  ),
                                  duration: Duration(milliseconds: 200),
                                  curve: Curves.ease,
                                  builder: (context, value, _) =>
                                      LinearProgressIndicator(
                                        value: value,
                                        borderRadius: BorderRadius.circular(8),
                                        minHeight: 8,
                                        color:
                                            Theme.of(context)
                                                .extension<TodoColorTheme>()!
                                                .primaryColors[widget
                                                .todoList
                                                .color],
                                        backgroundColor: Theme.of(
                                          context,
                                        ).shadowColor.withAlpha(80),
                                      ),
                                ),
                              ),
                              Text(
                                widget.todoList.title,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                PopupMenuButton(
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      child: Row(
                        children: [
                          Icon(Icons.center_focus_weak),
                          SizedBox(width: 6),
                          Text('Open Focus View'),
                        ],
                      ),
                      onTap: () => setState(() {
                        TodoListFocusView.openFocusView(
                          context,
                          widget.todoList,
                        );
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
                        children: [
                          Icon(Icons.edit),
                          SizedBox(width: 6),
                          Text('Edit'),
                        ],
                      ),
                      onTap: () => setState(() {
                        widget.editList(context, existingList: widget.todoList);
                      }),
                    ),
                    PopupMenuItem(
                      child: Row(
                        children: [
                          Icon(Icons.delete),
                          SizedBox(width: 6),
                          Text('Remove'),
                        ],
                      ),
                      onTap: () => setState(() {
                        widget.removeList(widget.todoList);
                      }),
                    ),
                    PopupMenuItem(
                      child: Row(
                        children: [
                          Icon(Icons.save_as),
                          SizedBox(width: 6),
                          Text('Export'),
                        ],
                      ),
                      onTap: () => widget.saveList(widget.todoList),
                    ),
                  ],
                  iconColor: Theme.of(context).canvasColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
