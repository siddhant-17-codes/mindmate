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
  String? category; // Optional: ZenQuotes does not provide category

  factory QuotesModel.fromJson(Map<String, dynamic> json) => QuotesModel(
    text: json["q"],
    author: json["a"],
    category: "inspiration", // You can hardcode or skip this if not needed
  );

  Map<String, dynamic> toJson() => {
    "q": text,
    "a": author,
    "category": category,
  };
}
