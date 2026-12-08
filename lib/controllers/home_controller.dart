import 'dart:math';
import 'package:mindmate/models/quote_model.dart';
import 'package:mindmate/services/api/quote_api_service.dart';
import 'package:get/get.dart';

class HomeController extends GetxController {
  static HomeController get to => Get.find();

  var isLoading = true.obs;
  var quoteList = <QuotesModel>[].obs;
  var quote = "".obs;

  get quoteText => quote.value;
  set quoteText(value) => quote.value = value;

  void fetchQuotes() async {
    Random random = Random();
    try {
      isLoading(true);
      quoteList.clear();
      var quotes = await QuotesApiService.fetchQuotes();
      List data = quotes.map((e) => e.text).toList();
      for (var text in data) {
        quoteList.add(QuotesModel(text: text as String));
      }
      if (quoteList.isNotEmpty) {
        quoteText = quoteList[random.nextInt(quoteList.length)].text!;
      }
    } catch (_) {
      // Quotes are decoration; a network failure must not break home.
    } finally {
      isLoading(false);
    }
  }

  @override
  void onInit() {
    fetchQuotes();
    super.onInit();
  }

  @override
  void onClose() {}
}
