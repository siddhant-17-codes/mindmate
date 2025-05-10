/* // lib/models/question_model.dart

class QuestionModel {
  final String questionText;
  final Map<String, double> options;

  QuestionModel({required this.questionText, required this.options});
}
*/

class QuestionModel {
  final String question;
  final List<String> options;

  QuestionModel({required this.question, required this.options});
}
