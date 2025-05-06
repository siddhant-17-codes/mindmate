/* import 'dart:convert';

List<SpecialistModel> specialistFromJson(String str) =>
    List<SpecialistModel>.from(
      json.decode(str).map((x) => SpecialistModel.fromJson(x)),
    );

String specialistToJson(List<SpecialistModel> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class SpecialistModel {
  String? name;
  String? surname;
  String? userimage;
  String? bio; // Renamed 'someinfo' to 'bio' for clarity
  String? officeNumber;
  List<String>? professionalTitles;
  List<String>? services;
  List<String>? ageGroups;
  List<String>? languages;
  String? province;
  String? suburb;
  int? rating; // Changed 'suggestStats' to 'rating' for better understanding
  String? latitude;
  String? longitude;

  SpecialistModel({
    this.name,
    this.surname,
    this.userimage,
    this.bio,
    this.officeNumber,
    this.professionalTitles,
    this.services,
    this.ageGroups,
    this.languages,
    this.province,
    this.suburb,
    this.rating,
    this.latitude,
    this.longitude,
  });

  factory SpecialistModel.fromJson(
    Map<String, dynamic> json,
  ) => SpecialistModel(
    name: json['name'],
    surname: json['surname'],
    userimage: json['userimage'],
    bio: json['bio'],
    officeNumber: json['officeNumber'],
    professionalTitles:
        json['professionalTitles'] != null
            ? List<String>.from(json['professionalTitles'])
            : null,
    services:
        json['services'] != null ? List<String>.from(json['services']) : null,
    ageGroups:
        json['ageGroups'] != null ? List<String>.from(json['ageGroups']) : null,
    languages:
        json['languages'] != null ? List<String>.from(json['languages']) : null,
    province: json['province'],
    suburb: json['suburb'],
    rating: json['rating'],
    latitude: json['latitude'],
    longitude: json['longitude'],
  );

  Map<String, dynamic> toJson() => {
    "name": name,
    "surname": surname,
    "userimage": userimage,
    "bio": bio,
    "officeNumber": officeNumber,
    "professionalTitles": List<dynamic>.from(professionalTitles!.map((x) => x)),
    "services": List<dynamic>.from(services!.map((x) => x)),
    "ageGroups": List<dynamic>.from(ageGroups!.map((x) => x)),
    "languages": List<dynamic>.from(languages!.map((x) => x)),
    "province": province,
    "suburb": suburb,
    "rating": rating,
    "latitude": latitude,
    "longitude": longitude,
  };
}
 */
