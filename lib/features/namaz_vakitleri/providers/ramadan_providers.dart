import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/prayer_times_service.dart';
import '../domain/models/religious_calendar_models.dart';
import '../services/ramadan_imsakiye_service.dart';
import 'prayer_providers.dart';
import 'spiritual_calendar_providers.dart';

final ramadanImsakiyeProvider =
    FutureProvider<List<ImsakiyeDayRow>>((ref) async {
  final city = ref.watch(selectedCityProvider);
  final ramadanStatus = ref.watch(
    spiritualCalendarOverviewProvider.select((o) => o.ramadanStatus),
  );
  return RamadanImsakiyeService.buildImsakiye(
    city: city,
    ramadanStart: ramadanStatus.startDate,
    totalDays: ramadanStatus.totalDays,
    today: DateTime.now(),
    kadirDate: ramadanStatus.kadirDate,
  );
});

final ramadanCountdownProvider =
    Provider.autoDispose<RamadanCountdownInfo?>((ref) {
  final city = ref.watch(selectedCityProvider);
  final timingsAsync = ref.watch(prayerTimingsProvider);
  final tick = ref.watch(timeTickerStreamProvider).valueOrNull;
  final now = tick ?? DateTime.now();

  final timings = timingsAsync.valueOrNull ??
      PrayerTimesService.calculateOfflinePrayerTimes(city, now);
  return RamadanImsakiyeService.computeCountdown(timings, now);
});
