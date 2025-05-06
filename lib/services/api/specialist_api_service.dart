/* import 'package:mindmate/models/specialist_model.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class SpecialistApiService {
  static var client = http.Client();

  static Future<List<SpecialistModel>> fetchSpecialists(String city) async {
    var response = await client.get(
      Uri.parse(
        'https://api.example.com/therapists?location=$city',
      ), // Replace with a real BetterHelp API
    );

    if (response.statusCode != 200) {
      Get.snackbar(
        'Error Loading Data!',
        'Server responded: ${response.statusCode}: ${response.reasonPhrase}',
      );
      return [];
    }
    return specialistFromJson(response.body);
  }
}
 */
