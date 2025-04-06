import 'dart:convert';

List<QuotesModel> quotesModelFromJson(String str) => List<QuotesModel>.from(
  json.decode(str).map((x) => QuotesModel.fromJson(x)),
);

String quotesModelToJson(List<QuotesModel> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class QuotesModel {
  QuotesModel({this.text, this.author, this.category});

  String? text;
  String? author;
  String?
  category; // Added category to classify quotes (e.g., motivation, mindfulness)

  factory QuotesModel.fromJson(Map<String, dynamic> json) => QuotesModel(
    text: json["text"],
    author: json["author"],
    category: json["category"],
  );

  Map<String, dynamic> toJson() => {
    "text": text,
    "author": author,
    "category": category,
  };
}
