import 'package:mindmate/models/quote_model.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class QuotesApiService {
  static var client = http.Client();

  static Future<List<QuotesModel>> fetchQuotes() async {
    var response = await client.get(
      Uri.parse('https://zenquotes.io/api/quotes'),
    );
    if (response.statusCode != 200) {
      Get.snackbar(
        'Error Loading Data!',
        'Server responded: ${response.statusCode}: ${response.reasonPhrase}',
      );
      return [];
    }
    var jsonString = response.body;
    return quotesModelFromJson(jsonString);
  }
}
