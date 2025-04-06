import 'dart:math';
import 'package:mindmate/models/quote_model.dart';
import 'package:mindmate/models/video_model.dart';
import 'package:mindmate/services/api/quote_api_service.dart';
import 'package:mindmate/services/api/remote_service.dart';
import 'package:get/get.dart';

class HomeController extends GetxController {
  static HomeController get to => Get.find();

  var isLoading = true.obs;
  var videoList = Snippet().obs;
  var pgToken = 'EAAaBlBUOkNBVQ'.obs;

  var snippetList = <Snippet>[].obs;
  var quoteList = <QuotesModel>[].obs;
  var quote = "".obs;

  get quoteText => quote.value;
  set quoteText(value) => quote.value = value;

  void fetchVideos() async {
    try {
      isLoading(true);
      snippetList.clear();
      var videos = await RemoteServices.fetchVideos(pgToken.value);
      pgToken.value = videos.nextPageToken!;
      List<Item>? dat = videos.items;
      List<Snippet?> data = dat!.map((e) => e.snippet).toList();
      for (var item in data) {
        snippetList.add(item!);
      }
    } finally {
      isLoading(false);
    }
  }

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
      var randomIndex = random.nextInt(quoteList.length);
      quoteText = quoteList[randomIndex].text!;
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
  void onReady() {
    fetchVideos();
    super.onReady();
  }

  @override
  void onClose() {}
}
