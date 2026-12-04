import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jyotish/jyotish.dart';
import 'package:path/path.dart' as p;

/// Generates `docs/data/panchang.json` for New Delhi using the `jyotish` library.
/// Run with: `flutter test tool/generate_panchang_site.dart`
void main() {
  test('generate New Delhi panchang site data', () async {
    const newDelhi = GeographicLocation(
      latitude: 28.6139,
      longitude: 77.2090,
      altitude: 216.0,
      timezone: 'Asia/Kolkata',
    );

    final jyotish = Jyotish();
    await jyotish.initialize(ephemerisPath: p.absolute('ephe'));

    try {
      final nowIst = DateTime.now().toUtc().add(
        const Duration(hours: 5, minutes: 30),
      );
      final startIstDate = DateTime.utc(
        nowIst.year,
        nowIst.month,
        nowIst.day,
      ).subtract(const Duration(days: 1));

      const totalDays = 31;
      final days = <Map<String, dynamic>>[];

      for (var i = 0; i < totalDays; i++) {
        final d = startIstDate.add(Duration(days: i));
        // 06:00 AM IST = 00:30 UTC
        final morningUtc = DateTime.utc(d.year, d.month, d.day)
            .subtract(const Duration(hours: 5, minutes: 30))
            .add(const Duration(hours: 6));

        final panchanga = await jyotish.calculatePanchanga(
          dateTime: morningUtc,
          location: newDelhi,
        );

        final tithiTransitions = await jyotish.getDailyTithiTransitions(
          date: morningUtc,
          location: newDelhi,
        );
        final nakTransitions = await jyotish.getDailyNakshatraTransitions(
          date: morningUtc,
          location: newDelhi,
        );
        final yogaTransitions = await jyotish.getDailyYogaTransitions(
          date: morningUtc,
          location: newDelhi,
        );
        final karanaTransitions = await jyotish.getDailyKaranaTransitions(
          date: morningUtc,
          location: newDelhi,
        );

        final samvatsara = await jyotish.getSamvatsara(
          dateTime: morningUtc,
          location: newDelhi,
        );
        final samvatsaraTransition = jyotish.getSamvatsaraTransition(
          gregorianYear: d.year,
        );

        final abhijit = await jyotish.calculateAbhijitMuhurta(
          date: morningUtc,
          location: newDelhi,
        );
        final brahma = await jyotish.calculateBrahmaMuhurta(
          date: morningUtc,
          location: newDelhi,
        );
        final vijaya = await jyotish.calculateVijayaMuhurta(
          date: morningUtc,
          location: newDelhi,
        );
        final godhuli = await jyotish.calculateGodhuliMuhurta(
          date: morningUtc,
          location: newDelhi,
        );
        final pratahSandhya = await jyotish.calculatePratahSandhya(
          date: morningUtc,
          location: newDelhi,
        );
        final sayahnaSandhya = await jyotish.calculateSayahnaSandhya(
          date: morningUtc,
          location: newDelhi,
        );
        final nishita = await jyotish.calculateNishitaMuhurta(
          date: morningUtc,
          location: newDelhi,
        );

        final muhurta = jyotish.calculateMuhurta(
          date: morningUtc,
          sunrise: panchanga.sunrise,
          sunset: panchanga.sunset,
          location: newDelhi,
          tithiPeriods: tithiTransitions
              .map((t) => (t.value.number, t.start, t.end))
              .toList(),
          nakshatraPeriods: nakTransitions
              .map((n) => (n.value.number, n.start, n.end))
              .toList(),
        );

        final gowri = await jyotish.getCurrentGowriPanchangam(
          dateTime: morningUtc,
          location: newDelhi,
        );

        final udayaLagnas = await jyotish.calculateUdayaLagnas(
          date: morningUtc,
          sunrise: panchanga.sunrise,
          location: newDelhi,
        );

        final panchakaSchedule = await jyotish.getDailyPanchakaRahitaSchedule(
          date: morningUtc,
          location: newDelhi,
        );

        final chart = await jyotish.calculateVedicChart(
          dateTime: morningUtc,
          location: newDelhi,
        );
        final sunLon = chart.planets[Planet.sun]?.longitude ?? 0.0;
        final suryaBaana = jyotish.calculateSuryaBaana(sunLongitude: sunLon);
        final homahuti = jyotish.getHomahutiDeity(
          weekday: panchanga.vara.weekday,
          nakshatraNumber: panchanga.nakshatra.number,
        );
        final rahuVasa = jyotish.getRahuVasa(nakshatra: panchanga.nakshatra);
        final nakShool = jyotish.getNakshatraShool(
          nakshatraNumber: panchanga.nakshatra.number,
        );
        final nak28Idx = panchanga.nakshatra.number >= 22
            ? panchanga.nakshatra.number
            : panchanga.nakshatra.number - 1;
        final anandadi = jyotish.getAnandadiYoga(
          weekday: panchanga.vara.weekday,
          nakshatra28Index: nak28Idx,
        );
        final tamilYoga = jyotish.getTamilYoga(
          nakshatraNumber: panchanga.nakshatra.number,
          weekday: panchanga.vara.weekday,
        );
        final monthlyPanchaka = jyotish.calculateMonthlyPanchaka(
          moonLongitude: panchanga.nakshatra.longitude,
          weekday: panchanga.vara.weekday,
        );

        days.add({
          'date': _fmtDate(d),
          'samvatsara': samvatsara,
          'samvatsaraTransition': samvatsaraTransition.nextSamvatsara,
          'vara': {
            'name': panchanga.vara.name,
            'lord': panchanga.vara.rulingPlanet.displayName,
          },
          'sunMoon': {
            'sunrise': _fmtIstTime(panchanga.sunrise),
            'sunset': _fmtIstTime(panchanga.sunset),
            'moonrise': panchanga.moonrise != null
                ? _fmtIstTime(panchanga.moonrise!)
                : '—',
            'moonset': panchanga.moonset != null
                ? _fmtIstTime(panchanga.moonset!)
                : '—',
          },
          'tithi': {
            'number': panchanga.tithi.number,
            'name': panchanga.tithi.name,
            'paksha': panchanga.tithi.paksha.sanskrit,
            'transitions': tithiTransitions
                .map(
                  (t) => {
                    'name': '${t.value.paksha.sanskrit} ${t.value.name}',
                    'start': _fmtIstTimeWithDay(t.start, d),
                    'end': _fmtIstTimeWithDay(t.end, d),
                  },
                )
                .toList(),
          },
          'nakshatra': {
            'number': panchanga.nakshatra.number,
            'name': panchanga.nakshatra.name,
            'pada': panchanga.nakshatra.pada,
            'lord': panchanga.nakshatra.rulingPlanet.displayName,
            'transitions': nakTransitions
                .map(
                  (n) => {
                    'name': n.value.name,
                    'lord': n.value.rulingPlanet.displayName,
                    'start': _fmtIstTimeWithDay(n.start, d),
                    'end': _fmtIstTimeWithDay(n.end, d),
                  },
                )
                .toList(),
          },
          'yoga': {
            'name': panchanga.yoga.name,
            'transitions': yogaTransitions
                .map(
                  (y) => {
                    'name': y.value.name,
                    'start': _fmtIstTimeWithDay(y.start, d),
                    'end': _fmtIstTimeWithDay(y.end, d),
                  },
                )
                .toList(),
          },
          'karana': {
            'name': panchanga.karana.name,
            'transitions': karanaTransitions
                .map(
                  (k) => {
                    'name': k.value.name,
                    'start': _fmtIstTimeWithDay(k.start, d),
                    'end': _fmtIstTimeWithDay(k.end, d),
                  },
                )
                .toList(),
          },
          'auspicious': {
            'brahmaMuhurta':
                '${_fmtIstTime(brahma.startTime)} – ${_fmtIstTime(brahma.endTime)}',
            'pratahSandhya':
                '${_fmtIstTime(pratahSandhya.start)} – ${_fmtIstTime(pratahSandhya.end)}',
            'abhijitMuhurta':
                '${_fmtIstTime(abhijit.startTime)} – ${_fmtIstTime(abhijit.endTime)}',
            'vijayaMuhurta':
                '${_fmtIstTime(vijaya.start)} – ${_fmtIstTime(vijaya.end)}',
            'godhuliMuhurta':
                '${_fmtIstTime(godhuli.start)} – ${_fmtIstTime(godhuli.end)}',
            'sayahnaSandhya':
                '${_fmtIstTime(sayahnaSandhya.start)} – ${_fmtIstTime(sayahnaSandhya.end)}',
            'nishitaMuhurta':
                '${_fmtIstTime(nishita.start)} – ${_fmtIstTime(nishita.end)}',
          },
          'inauspicious': {
            'rahuKalam': muhurta.inauspiciousPeriods.rahukalam != null
                ? _fmtPeriod(muhurta.inauspiciousPeriods.rahukalam!)
                : '—',
            'gulikaKalam': muhurta.inauspiciousPeriods.gulikalam != null
                ? _fmtPeriod(muhurta.inauspiciousPeriods.gulikalam!)
                : '—',
            'yamagandam': muhurta.inauspiciousPeriods.yamagandam != null
                ? _fmtPeriod(muhurta.inauspiciousPeriods.yamagandam!)
                : '—',
            'durMuhurtam': (muhurta.inauspiciousPeriods.durMuhurtam ?? const [])
                .map(_fmtPeriod)
                .toList(),
          },
          'choghadiya': {
            'day': muhurta.choghadiya.daytimePeriods
                .map(
                  (c) => {
                    'name': c.type.name,
                    'auspicious': c.type.isAuspicious,
                    'start': _fmtIstTime(c.startTime),
                    'end': _fmtIstTime(c.endTime),
                  },
                )
                .toList(),
            'night': muhurta.choghadiya.nighttimePeriods
                .map(
                  (c) => {
                    'name': c.type.name,
                    'auspicious': c.type.isAuspicious,
                    'start': _fmtIstTimeWithDay(c.startTime, d),
                    'end': _fmtIstTimeWithDay(c.endTime, d),
                  },
                )
                .toList(),
          },
          'hora': muhurta.horaPeriods
              .map(
                (h) => {
                  'lord': h.lord.displayName,
                  'daytime': h.isDaytime,
                  'start': _fmtIstTimeWithDay(h.startTime, d),
                  'end': _fmtIstTimeWithDay(h.endTime, d),
                },
              )
              .toList(),
          'panchakaRahita': panchakaSchedule
              .map(
                (p) => {
                  'type': p.type.displayName,
                  'auspicious': p.type.isAuspicious,
                  'start': _fmtIstTimeWithDay(p.startTime, d),
                  'end': _fmtIstTimeWithDay(p.endTime, d),
                },
              )
              .toList(),
          'udayaLagna': udayaLagnas
              .map(
                (u) => {
                  'sign': u.rashiName,
                  'start': _fmtIstTimeWithDay(u.startTime, d),
                  'end': _fmtIstTimeWithDay(u.endTime, d),
                },
              )
              .toList(),
          'specialYogas': muhurta.specialYogas
              .map(
                (y) => {
                  'name': y.type.displayName,
                  'auspicious': y.type.isAuspicious,
                  'start': _fmtIstTimeWithDay(y.startTime, d),
                  'end': _fmtIstTimeWithDay(y.endTime, d),
                },
              )
              .toList(),
          'extras': {
            'gowriMorning': gowri.type.name,
            'anandadiYoga': anandadi.name,
            'tamilYoga': tamilYoga.displayName,
            'homahuti': homahuti.displayName,
            'suryaBaana': suryaBaana.type.displayName,
            'rahuVasa': rahuVasa.location,
            'nakshatraShool': nakShool.direction,
            'monthlyPanchaka': monthlyPanchaka.isActive
                ? (monthlyPanchaka.type?.displayName ?? 'Active')
                : 'None',
          },
        });
      }

      final payload = {
        'generatedAtUtc': DateTime.now().toUtc().toIso8601String(),
        'library': 'jyotish v2.20.8',
        'location': {
          'name': 'New Delhi, India',
          'latitude': newDelhi.latitude,
          'longitude': newDelhi.longitude,
          'altitude': newDelhi.altitude,
          'timezone': 'IST (UTC+05:30)',
        },
        'days': days,
      };

      final outFile = File(p.join('docs', 'data', 'panchang.json'));
      outFile.parent.createSync(recursive: true);
      outFile.writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert(payload),
      );
      expect(days.length, totalDays);
    } finally {
      jyotish.dispose();
    }
  });
}

DateTime _toIst(DateTime dt) =>
    dt.toUtc().add(const Duration(hours: 5, minutes: 30));

String _fmtDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _fmtIstTime(DateTime dt) {
  final ist = _toIst(dt);
  final h24 = ist.hour;
  final h12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
  final m = ist.minute.toString().padLeft(2, '0');
  final ampm = h24 >= 12 ? 'PM' : 'AM';
  return '${h12.toString().padLeft(2, '0')}:$m $ampm';
}

String _fmtIstTimeWithDay(DateTime dt, DateTime baseIstDate) {
  final ist = _toIst(dt);
  final baseStr = _fmtIstTime(dt);
  final dtDate = DateTime.utc(ist.year, ist.month, ist.day);
  final diff = dtDate.difference(baseIstDate).inDays;
  if (diff > 0) return '$baseStr (+${diff}d)';
  if (diff < 0) return '$baseStr (${diff}d)';
  return baseStr;
}

String _fmtPeriod(TimePeriod p) =>
    '${_fmtIstTime(p.start)} – ${_fmtIstTime(p.end)}';
