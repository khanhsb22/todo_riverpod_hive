import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

part 'todo.g.dart';

@HiveType(typeId: 0)
class Todo extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  bool completed;

  Todo({required this.id, required this.title, this.completed = false});

  Todo copyWith({String? id, String? title, bool? completed}) {
    return Todo(
      id: id ?? this.id,
      title: title ?? this.title,
      completed: completed ?? this.completed,
    );
  }
}

class TodoListNotifier extends StateNotifier<List<Todo>> {
  TodoListNotifier(this.box) : super(box.values.toList());

  final Box<Todo> box;
  final _uuid = const Uuid();

  Future<void> add(String title) async {
    final todo = Todo(id: _uuid.v4(), title: title);
    await box.put(todo.id, todo);
    state = box.values.toList();
  }

  Future<void> toggle(String id) async {
    final todo = box.get(id);
    if (todo == null) return;
    final updated = todo.copyWith(completed: !todo.completed);
    await box.put(id, updated);
    state = box.values.toList();
  }

  Future<void> remove(String id) async {
    await box.delete(id);
    state = box.values.toList();
  }
}

final todoListProvider =
    StateNotifierProvider<TodoListNotifier, List<Todo>>((ref) {
  throw UnimplementedError("Initialized in main()");
});

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(TodoAdapter());
  final box = await Hive.openBox<Todo>('todos');

  runApp(ProviderScope(overrides: [
    todoListProvider.overrideWith((ref) => TodoListNotifier(box)),
  ], child: const TodoApp()));

}

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Todo Hive",
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      home: const TodoHomePage(),
    );
  }
}

class TodoHomePage extends ConsumerWidget {
  const TodoHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todos = ref.watch(todoListProvider);
    final controller = TextEditingController();

    return Scaffold(
      appBar: AppBar(title: const Text("Todo (Hive + Riverpod)")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    onSubmitted: (_) {
                      ref.read(todoListProvider.notifier).add(controller.text);
                      controller.clear();
                    },
                    decoration: const InputDecoration(
                      hintText: "Thêm công việc...",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    ref.read(todoListProvider.notifier).add(controller.text);
                    controller.clear();
                  },
                  child: const Text("Add"),
                )
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: todos.length,
              itemBuilder: (context, i) {
                final t = todos[i];
                return Dismissible(
                  key: ValueKey(t.id),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) =>
                      ref.read(todoListProvider.notifier).remove(t.id),
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  child: CheckboxListTile(
                    title: Text(t.title),
                    value: t.completed,
                    onChanged: (_) =>
                        ref.read(todoListProvider.notifier).toggle(t.id),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
