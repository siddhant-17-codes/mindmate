import 'dart:convert';

List<Task> taskListFromJson(String str) =>
    List<Task>.from(json.decode(str).map((x) => Task.fromJson(x)));

String taskListToJson(List<Task> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class Task {
  String? text;
  bool done;
  DateTime? dueDate; // Added dueDate to track deadlines

  Task({this.text, this.done = false, this.dueDate});

  factory Task.fromJson(Map<String, dynamic> json) => Task(
    text: json['text'] is String ? json['text'] as String : '',
    done: json['done'] == true,
    dueDate:
        json['dueDate'] is String
            ? DateTime.tryParse(json['dueDate'] as String)
            : null,
  );

  Map<String, dynamic> toJson() => {
    'text': text,
    'done': done,
    'dueDate': dueDate?.toIso8601String(),
  };
}
