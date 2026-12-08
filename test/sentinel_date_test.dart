// SentinelDateParts tests — Picard $year() / $month() / $day()
// date-part extraction, plus the Sentinel audit YEAR wiring: a full
// date in the YEAR tag still carries its year.
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/sentinel_date.dart';
import 'package:sovereign_tagger/core/sentinel_policy.dart';

Map<String, String> _tagsWithYear(String year) => {
      'TITLE': 'Neon Rain',
      'ARTIST': 'SAMPLE ARTIST',
      'ALBUM_ARTIST': 'SAMPLE ARTIST',
      'ALBUM': 'SAMPLE ALBUM',
      'TRACK': '01',
      'YEAR': year,
      'GENRE': 'Rock',
    };

void main() {
  group('splitDate', () {
    test('ymd is the default order', () {
      expect(
        SentinelDateParts.splitDate('2024-03-15'),
        (year: '2024', month: '03', day: '15'),
      );
    });

    test('dmy and mdy remap the parts', () {
      expect(
        SentinelDateParts.splitDate('15/03/2024', order: 'dmy'),
        (year: '2024', month: '03', day: '15'),
      );
      expect(
        SentinelDateParts.splitDate('03/15/2024', order: 'mdy'),
        (year: '2024', month: '03', day: '15'),
      );
    });

    test('unknown order reads as ymd', () {
      expect(
        SentinelDateParts.splitDate('2024-03-15', order: 'xyz'),
        (year: '2024', month: '03', day: '15'),
      );
    });

    test('missing parts become empty strings', () {
      expect(
        SentinelDateParts.splitDate('2024'),
        (year: '2024', month: '', day: ''),
      );
      expect(
        SentinelDateParts.splitDate(''),
        (year: '', month: '', day: ''),
      );
    });

    test('any non-digit run is a separator', () {
      expect(
        SentinelDateParts.splitDate('2024.03.15'),
        (year: '2024', month: '03', day: '15'),
      );
    });
  });

  group('extractYear', () {
    test('full date and bare year both yield the year', () {
      expect(SentinelDateParts.extractYear('2024-03-15'), 2024);
      expect(SentinelDateParts.extractYear('2024'), 2024);
    });

    test('order argument is honoured', () {
      expect(
        SentinelDateParts.extractYear('15/03/2024', order: 'dmy'),
        2024,
      );
      expect(
        SentinelDateParts.extractYear('03/15/2024', order: 'mdy'),
        2024,
      );
    });

    test('two-digit years, empty and null yield null', () {
      expect(SentinelDateParts.extractYear('24-03-15'), isNull);
      expect(SentinelDateParts.extractYear(''), isNull);
      expect(SentinelDateParts.extractYear(null), isNull);
    });
  });

  group('extractMonth / extractDay', () {
    test('parts parse and validate their ranges', () {
      expect(SentinelDateParts.extractMonth('2024-03-15'), 3);
      expect(SentinelDateParts.extractDay('2024-03-15'), 15);
      expect(SentinelDateParts.extractMonth('2024-13-15'), isNull);
      expect(SentinelDateParts.extractDay('2024-03-32'), isNull);
      expect(SentinelDateParts.extractMonth('2024'), isNull);
    });

    test('single-digit parts parse', () {
      expect(SentinelDateParts.extractMonth('2024-3-5'), 3);
      expect(SentinelDateParts.extractDay('2024-3-5'), 5);
    });
  });

  group('SentinelPolicy.audit YEAR', () {
    test('full-date YEAR is not MISSING_YEAR', () {
      final audit = SentinelPolicy.audit(_tagsWithYear('2024-03-15'), '');
      expect(audit.issues, isNot(contains('MISSING_YEAR')));
    });

    test('bare four-digit YEAR is not MISSING_YEAR', () {
      final audit = SentinelPolicy.audit(_tagsWithYear('2024'), '');
      expect(audit.issues, isNot(contains('MISSING_YEAR')));
    });

    test('two-digit year and empty year are still MISSING_YEAR', () {
      expect(
        SentinelPolicy.audit(_tagsWithYear('24'), '').issues,
        contains('MISSING_YEAR'),
      );
      expect(
        SentinelPolicy.audit(_tagsWithYear(''), '').issues,
        contains('MISSING_YEAR'),
      );
    });
  });
}
