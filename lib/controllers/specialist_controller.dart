/* import 'package:mindmate/models/specialist_model.dart';
import 'package:mindmate/services/api/specialist_api_service.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

class SpecialistController extends GetxController {
  static SpecialistController get to => Get.find();
  var isLoading = true.obs;
  var specialistList = <SpecialistModel>[].obs;
  var addressList = <Placemark>[].obs;

  final _selectedCity = 'kolkata'.obs;
  get selectedCity => _selectedCity.value;
  set selectedCity(value) => _selectedCity.value = value;

  final _lat = 0.0.obs;
  get lat => _lat.value;
  set lat(value) => _lat.value = value;

  final _long = 0.0.obs;
  get long => _long.value;
  set long(value) => _long.value = value;

  @override
  void onInit() {
    super.onInit();
    determinePosition();
    fetchSpecialists(selectedCity);
  }

  updateCity(String value) {
    if (value != selectedCity) {
      selectedCity = value;
      fetchSpecialists(selectedCity);
    }
  }

  void determinePosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return Future.error('Location services are disabled.');

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return Future.error('Location permissions are permanently denied.');
    }

    Position coordinates = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    lat = coordinates.latitude;
    long = coordinates.longitude;
  }

  void fetchSpecialists(String city) async {
    try {
      isLoading(true);
      var specialists = await SpecialistApiService.fetchSpecialists(city);
      specialistList.assignAll(specialists);
    } finally {
      isLoading(false);
    }
  }
}
 */
