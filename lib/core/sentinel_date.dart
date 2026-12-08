// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
//
// SentinelDateParts — Picard `$year()` / `$month()` / `$day()`
// date-part extraction, re-implemented in Dart from the behavioral
// spec.
//
// Picard (GPL-2.0-or-later, metabrainz/picard, master `5bbe08a`),
// behavior read from `picard/script/functions.py`: `_split_date()`
// splits the date on runs of non-digits and maps the parts by order
// (`ymd` default, `mdy`, `dmy`); `func_year` / `func_month` /
// `func_day` return the mapped part. No Picard source is pasted here.
//
// Tagger deltas (deliberate):
// - Picard returns the raw string part, unvalidated. Sentinel YEAR
//   must be exactly four digits (the audit flags anything else
//   MISSING_YEAR), so `extractYear` returns null unless the year part
//   is a four-digit year, and `extractMonth` / `extractDay` return
//   null outside their real ranges. The raw split is still exposed
//   as `splitDate()` for callers that want Picard's exact shape.
// - This is the piece the Kid3 gap leaves open (Kid3 has no date-part
//   function): a full `TDRC` date in, a Sentinel YEAR out.

/// A date split into its parts. Parts are the raw strings Picard's
/// `_split_date()` returns — '' when the input had no part there.
typedef SentinelDateSplit = ({String year, String month, String day});

/// Date-part extraction in the shape of Picard's `$year()` /
/// `$month()` / `$day()` script functions.
class SentinelDateParts {
  /// Split [raw] into year/month/day parts. The date is split on runs
  /// of non-digits; missing parts become ''. [order] is 'ymd'
  /// (default), 'mdy', or 'dmy'; anything else reads as 'ymd',
  /// matching Picard.
  static SentinelDateSplit splitDate(String raw, {String order = 'ymd'}) {
    final parts = raw
        .trim()
        .split(RegExp(r'\D+'))
        .where((p) => p.isNotEmpty)
        .toList();
    while (parts.length < 3) {
      parts.add('');
    }
    switch (order.toLowerCase()) {
      case 'dmy':
        return (year: parts[2], month: parts[1], day: parts[0]);
      case 'mdy':
        return (year: parts[2], month: parts[0], day: parts[1]);
      default:
        return (year: parts[0], month: parts[1], day: parts[2]);
    }
  }

  /// The year part of [raw] as an int, or null when it is not a
  /// four-digit year. A full date ('2024-03-15'), a bare year
  /// ('2024'), and a year in any [order] all yield 2024; a two-digit
  /// year ('24-03-15'), an empty string, and null yield null.
  static int? extractYear(String? raw, {String order = 'ymd'}) {
    if (raw == null) return null;
    final year = splitDate(raw, order: order).year;
    if (!RegExp(r'^\d{4}$').hasMatch(year)) return null;
    final value = int.parse(year);
    if (value < 1000 || value > 2999) return null;
    return value;
  }

  /// The month part of [raw] as an int (1-12), or null when absent or
  /// out of range.
  static int? extractMonth(String? raw, {String order = 'ymd'}) {
    if (raw == null) return null;
    final month = splitDate(raw, order: order).month;
    final value = int.tryParse(month);
    if (value == null || value < 1 || value > 12) return null;
    return value;
  }

  /// The day part of [raw] as an int (1-31), or null when absent or
  /// out of range.
  static int? extractDay(String? raw, {String order = 'ymd'}) {
    if (raw == null) return null;
    final day = splitDate(raw, order: order).day;
    final value = int.tryParse(day);
    if (value == null || value < 1 || value > 31) return null;
    return value;
  }
}
