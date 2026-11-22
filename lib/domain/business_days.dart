/// Mån–fre räknas som arbetsdagar. Helger hoppas över i alla beräkningar,
/// eftersom både beställningar och leveranser sker på vardagar.
bool isBusinessDay(DateTime day) => day.weekday <= DateTime.friday;

/// Datum utan klockslag, i lokal tid.
DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Kalenderaritmetik som inte påverkas av sommartid.
DateTime addCalendarDays(DateTime value, int days) =>
    DateTime(value.year, value.month, value.day + days);

/// Första arbetsdagen efter [day].
DateTime nextBusinessDay(DateTime day) {
  var result = addCalendarDays(dateOnly(day), 1);
  while (!isBusinessDay(result)) {
    result = addCalendarDays(result, 1);
  }
  return result;
}

/// Senaste arbetsdagen före [day].
DateTime previousBusinessDay(DateTime day) {
  var result = addCalendarDays(dateOnly(day), -1);
  while (!isBusinessDay(result)) {
    result = addCalendarDays(result, -1);
  }
  return result;
}

/// [day] självt om det är en arbetsdag, annars närmaste arbetsdag före.
DateTime businessDayOnOrBefore(DateTime day) {
  var result = dateOnly(day);
  while (!isBusinessDay(result)) {
    result = addCalendarDays(result, -1);
  }
  return result;
}

/// Lägger till [days] arbetsdagar. Är [from] en helgdag börjar räkningen
/// nästa arbetsdag.
DateTime addBusinessDays(DateTime from, int days) {
  var result = dateOnly(from);
  var remaining = days;
  while (remaining > 0) {
    result = addCalendarDays(result, 1);
    if (isBusinessDay(result)) remaining--;
  }
  return result;
}
