import 'package:bau_emb/domain/business_days.dart';
import 'package:flutter_test/flutter_test.dart';

// November 2026: 20 = fredag, 21 = lördag, 22 = söndag, 23 = måndag,
// 27 = fredag, 30 = måndag.
DateTime _d(int day, [int month = 11]) => DateTime(2026, month, day);

void main() {
  test('helger är inte arbetsdagar', () {
    expect(isBusinessDay(_d(20)), isTrue);
    expect(isBusinessDay(_d(21)), isFalse);
    expect(isBusinessDay(_d(22)), isFalse);
    expect(isBusinessDay(_d(23)), isTrue);
  });

  test('nästa arbetsdag hoppar över helgen', () {
    expect(nextBusinessDay(_d(20)), _d(23));
    expect(nextBusinessDay(_d(23)), _d(24));
  });

  test('föregående arbetsdag hoppar över helgen', () {
    expect(previousBusinessDay(_d(23)), _d(20));
    expect(previousBusinessDay(_d(24)), _d(23));
  });

  test('närmaste arbetsdag före en helgdag', () {
    expect(businessDayOnOrBefore(_d(21)), _d(20));
    expect(businessDayOnOrBefore(_d(23)), _d(23));
  });

  test('arbetsdagar räknas utan helger', () {
    expect(addBusinessDays(_d(23), 2), _d(25));
    expect(addBusinessDays(_d(20), 2), _d(24));
    // Fre 27 nov + 1 = mån 30 nov, + 2 = tis 1 dec, + 4 = tors 3 dec.
    expect(addBusinessDays(_d(27), 4), _d(3, 12));
    expect(addBusinessDays(_d(23), 0), _d(23));
  });

  test('kalenderaritmetik behåller datum över månadsskiften', () {
    expect(addCalendarDays(_d(30), 1), _d(1, 12));
    expect(dateOnly(DateTime(2026, 11, 23, 14, 30)), _d(23));
  });
}
