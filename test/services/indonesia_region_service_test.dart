import 'package:flutter_test/flutter_test.dart';
import 'package:airly/services/indonesia_region_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late IndonesiaRegionService service;

  setUpAll(() async {
    service = await IndonesiaRegionService.load();
  });

  group('IndonesiaRegionService dataset validation', () {
    test('loads all administrative regions', () {
      expect(service.provinceCount, 38);
      expect(service.regencyCount, 514);
      expect(service.districtCount, 7285);
    });

    test('all region IDs are unique within each level', () {
      expect(
        service.provinces.map((region) => region.id).toSet().length,
        service.provinceCount,
      );

      expect(
        service.regencies.map((region) => region.id).toSet().length,
        service.regencyCount,
      );

      expect(
        service.districts.map((region) => region.id).toSet().length,
        service.districtCount,
      );
    });

    test('all regencies reference valid provinces', () {
      for (final regency in service.regencies) {
        expect(
          service.getProvinceById(regency.provinceId!),
          isNotNull,
          reason: '${regency.name} has invalid province reference',
        );
      }
    });

    test('all districts reference valid regencies and provinces', () {
      for (final district in service.districts) {
        final regency = service.getRegencyById(district.regencyId!);
        final province = service.getProvinceById(district.provinceId!);

        expect(
          regency,
          isNotNull,
          reason: '${district.name} has invalid regency reference',
        );

        expect(
          province,
          isNotNull,
          reason: '${district.name} has invalid province reference',
        );

        expect(district.provinceName, province?.name);
      }
    });

    test('Makassar hierarchy and filtering are correct', () {
      const makassarId = '7371';
      const southSulawesiId = '73';

      final makassar = service.getRegencyById(makassarId);

      expect(makassar, isNotNull);
      expect(makassar!.name, 'Kota Makassar');
      expect(makassar.provinceId, southSulawesiId);

      final makassarDistricts = service.getDistrictsByRegency(makassarId);

      expect(makassarDistricts, hasLength(15));

      expect(
        makassarDistricts.every(
          (district) => district.provinceId == southSulawesiId,
        ),
        isTrue,
      );

      expect(
        makassarDistricts.every(
          (district) => district.provinceName == 'Sulawesi Selatan',
        ),
        isTrue,
      );

      final mariso = makassarDistricts.firstWhere(
        (district) => district.name == 'Mariso',
      );

      expect(mariso.id, '737101');
      expect(mariso.displayName, contains('Kota Makassar'));
    });

    test('filtering by province returns matching regions', () {
      const southSulawesiId = '73';

      final regencies = service.getRegenciesByProvince(southSulawesiId);

      final districts = service.getDistrictsByProvince(southSulawesiId);

      expect(regencies, isNotEmpty);
      expect(districts, isNotEmpty);

      expect(
        regencies.every((regency) => regency.provinceId == southSulawesiId),
        isTrue,
      );

      expect(
        districts.every((district) => district.provinceId == southSulawesiId),
        isTrue,
      );
    });

    test('region coordinates are valid', () {
      final allRegions = [
        ...service.provinces,
        ...service.regencies,
        ...service.districts,
      ];

      for (final region in allRegions) {
        expect(region.latitude, inInclusiveRange(-11, 6));
        expect(region.longitude, inInclusiveRange(95, 141));
      }
    });

    test('district location model conversion works', () {
      final mariso = service
          .getDistrictsByRegency('7371')
          .firstWhere((district) => district.name == 'Mariso');

      final location = mariso.toLocationModel();

      expect(location.country, 'Indonesia');
      expect(location.countryCode, 'ID');
      expect(location.name, 'Mariso');
      expect(location.latitude, mariso.latitude);
      expect(location.longitude, mariso.longitude);
    });
  });
}
