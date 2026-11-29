import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/indonesia_region_model.dart';

class IndonesiaRegionService {
  final List<IndonesiaRegionModel> _provinces;
  final List<IndonesiaRegionModel> _regencies;
  final List<IndonesiaRegionModel> _districts;

  final Map<String, IndonesiaRegionModel> _provinceById;
  final Map<String, IndonesiaRegionModel> _regencyById;

  IndonesiaRegionService._({
    required List<IndonesiaRegionModel> provinces,
    required List<IndonesiaRegionModel> regencies,
    required List<IndonesiaRegionModel> districts,
  }) : _provinces = List.unmodifiable(provinces),
       _regencies = List.unmodifiable(regencies),
       _districts = List.unmodifiable(districts),
       _provinceById = {
         for (final province in provinces) province.id: province,
       },
       _regencyById = {for (final regency in regencies) regency.id: regency};

  static Future<IndonesiaRegionService>? _loadFuture;

  static Future<IndonesiaRegionService> load() {
    return _loadFuture ??= _loadData();
  }

  static Future<IndonesiaRegionService> _loadData() async {
    final provinceJson = await rootBundle.loadString(
      'assets/data/indonesia/provinces.json',
    );

    final regencyJson = await rootBundle.loadString(
      'assets/data/indonesia/regencies.json',
    );

    final districtJson = await rootBundle.loadString(
      'assets/data/indonesia/districts.json',
    );

    final provinces = (jsonDecode(provinceJson) as List<dynamic>)
        .map(
          (item) => IndonesiaRegionModel.fromProvinceJson(
            item as Map<String, dynamic>,
          ),
        )
        .toList();

    final provinceMap = {
      for (final province in provinces) province.id: province,
    };

    final regencies = (jsonDecode(regencyJson) as List<dynamic>)
        .map(
          (item) => IndonesiaRegionModel.fromRegencyJson(
            item as Map<String, dynamic>,
          ),
        )
        .toList();

    final districts = (jsonDecode(districtJson) as List<dynamic>).map((item) {
      final json = item as Map<String, dynamic>;

      return IndonesiaRegionModel.fromDistrictJson(
        json,
        provinceName: provinceMap[json['province_id'].toString()]?.name,
      );
    }).toList();

    return IndonesiaRegionService._(
      provinces: provinces,
      regencies: regencies,
      districts: districts,
    );
  }

  List<IndonesiaRegionModel> get provinces => _provinces;

  List<IndonesiaRegionModel> get regencies => _regencies;

  List<IndonesiaRegionModel> get districts => _districts;

  int get provinceCount => _provinces.length;

  int get regencyCount => _regencies.length;

  int get districtCount => _districts.length;

  IndonesiaRegionModel? getProvinceById(String id) {
    return _provinceById[id];
  }

  IndonesiaRegionModel? getRegencyById(String id) {
    return _regencyById[id];
  }

  List<IndonesiaRegionModel> getRegenciesByProvince(String provinceId) {
    return _regencies
        .where((regency) => regency.provinceId == provinceId)
        .toList();
  }

  List<IndonesiaRegionModel> getDistrictsByRegency(String regencyId) {
    return _districts
        .where((district) => district.regencyId == regencyId)
        .toList();
  }

  List<IndonesiaRegionModel> getDistrictsByProvince(String provinceId) {
    return _districts
        .where((district) => district.provinceId == provinceId)
        .toList();
  }
}
