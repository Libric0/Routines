// Copyright (C) 2026 Fredrik Konrad <fredrik.konrad@posteo.net>
//
// This file is part of Routines.
//
// Routines is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.
//
// Routines is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License along with Routines. If not, see <https://www.gnu.org/licenses/>.

import 'package:material_ui/material_ui.dart';
import 'package:routines/main.dart';
import 'package:routines/models/todo_list.dart';

class TodoListFocusView extends StatefulWidget {
  final TodoList todoList;
  final int initialPage;
  const TodoListFocusView(this.todoList, {this.initialPage = 0, super.key});

  @override
  State<TodoListFocusView> createState() => _TodoListFocusViewState();

  static Future<void> openFocusView(
    BuildContext context,
    TodoList todoList,
  ) async {
    // Checking for Gaps and Asking where to start
    int firstGapLocation = -1;
    int lastTrue = -1;
    int maybeGapLocation = -1;
    for (int i = 0; i < todoList.length; i++) {
      if (todoList[i].checked) {
        lastTrue = i;
      }
      if (!todoList[i].checked && maybeGapLocation == -1) {
        maybeGapLocation = i;
      }
      // This can only happen in the one after setting maybeGapLocation
      if (firstGapLocation == -1 &&
          maybeGapLocation != -1 &&
          todoList[i].checked) {
        firstGapLocation = maybeGapLocation;
      }
    }
    int initialPage = 0;
    // If there is a gap, we ask whether it should be skipped or not
    if (firstGapLocation != -1) {
      initialPage =
          await showDialog(
            context: context,
            builder: (context) => SimpleDialog(
              title: Text('Where to Start?'),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                    vertical: 10,
                  ),
                  child: Text(
                    'You have skipped some tasks and completed some later ones. Where should the Focus View start?',
                  ),
                ),
                MaterialButton(
                  onPressed: () => Navigator.of(context).pop(0),
                  child: Text('From the Beginning'),
                ),
                MaterialButton(
                  onPressed: () => Navigator.of(context).pop(firstGapLocation),
                  child: Text('At first Gap'),
                ),
                if (lastTrue != todoList.length - 1)
                  MaterialButton(
                    onPressed: () => Navigator.of(context).pop(lastTrue + 1),
                    child: Text('After last checked Task'),
                  ),
              ],
            ),
          ) ??
          -1;
    } else if (lastTrue != todoList.length - 1) {
      initialPage = lastTrue + 1;
    } else if (lastTrue == todoList.length - 1) {
      // If we go back to the start, we also want the todolist to have no items checked
      todoList.reset();
    }

    if (initialPage != -1) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) =>
              TodoListFocusView(todoList, initialPage: initialPage),
        ),
      );
    }
  }
}

class _TodoListFocusViewState extends State<TodoListFocusView> {
  int _currentPage = 0;

  void completeList() {}

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage;
  }

  @override
  Widget build(BuildContext context) {
    PageController pageController = PageController(
      initialPage: widget.initialPage,
    );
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
        body: SafeArea(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.arrow_back),
                  ),
                  Expanded(child: Container()),
                  IconButton(
                    onPressed: _currentPage == 0
                        ? null
                        : () {
                            if (_currentPage != 0) {
                              widget.todoList.reset();
                              pageController.animateToPage(
                                0,
                                duration: Duration(milliseconds: 200),
                                curve: Curves.ease,
                              );
                            }
                          },
                    tooltip: 'Restart Routine',
                    icon: Icon(Icons.restart_alt),
                  ),
                  IconButton(
                    onPressed: _currentPage == 0
                        ? null
                        : () {
                            if (_currentPage != 0) {
                              widget.todoList.setItemChecked(
                                _currentPage - 1,
                                false,
                              );
                              pageController.animateToPage(
                                _currentPage - 1,
                                duration: Duration(milliseconds: 200),
                                curve: Curves.ease,
                              );
                            }
                          },
                    tooltip: 'Undo Check',
                    icon: Icon(Icons.undo),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: 0.0,
                    end: (_currentPage) / widget.todoList.length,
                  ),
                  duration: Duration(milliseconds: 600),
                  curve: Curves.elasticOut,
                  builder: (context, value, _) => LinearProgressIndicator(
                    color: Theme.of(context)
                        .extension<TodoColorTheme>()!
                        .primaryColors[widget.todoList.color],
                    value: value,
                    borderRadius: BorderRadius.circular(8),
                    minHeight: 16,
                  ),
                ),
              ),
              Expanded(
                child: PageView(
                  physics: NeverScrollableScrollPhysics(),
                  controller: pageController,
                  children: [
                    for (int i = 0; i < widget.todoList.length; i++)
                      FocusTodoItem(
                        widget: widget,
                        i: i,
                        onCompleted: () {
                          pageController.animateToPage(
                            _currentPage + 1,
                            duration: Duration(milliseconds: 200),
                            curve: Curves.ease,
                          );
                          widget.todoList.setItemChecked(i, true);
                        },
                      ),
                    RoutineCompletedPage(() {
                      pageController.animateToPage(
                        0,
                        duration: Duration(milliseconds: 200),
                        curve: Curves.ease,
                      );
                      widget.todoList.reset();
                    }, widget.todoList.reset),
                  ],
                  onPageChanged: (value) => setState(() {
                    _currentPage = value;
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FocusTodoItem extends StatelessWidget {
  const FocusTodoItem({
    super.key,
    required this.widget,
    required this.i,
    required this.onCompleted,
  });

  final void Function() onCompleted;
  final TodoListFocusView widget;
  final int i;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Text(
                widget.todoList[i].content,
                style: Theme.of(context).textTheme.headlineLarge,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(40.0),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(shape: CircleBorder()),
              onPressed: onCompleted,
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Icon(Icons.check_rounded, size: 60),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class RoutineCompletedPage extends StatelessWidget {
  void Function() restartRoutine;
  void Function() resetTodoList;
  RoutineCompletedPage(this.restartRoutine, this.resetTodoList, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(height: 80),
        Text('🎉Awesome🎉', style: Theme.of(context).textTheme.headlineLarge),
        SizedBox(height: 8),
        Text('You\'ve finished this routine!'),
        Expanded(child: Container()),
        ElevatedButton(
          onPressed: () {
            resetTodoList();
            Navigator.of(context).pop();
          },
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              'Go Back',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        SizedBox(height: 8),
        ElevatedButton(
          onPressed: restartRoutine,
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              'Restart Routine',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        SizedBox(height: 80),
      ],
    );
  }
}
