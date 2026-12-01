import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/gamification/providers/gamification_providers.dart';
import '../../features/hatim/providers/hatim_providers.dart';
import '../../features/kuran/data/islamic_bookshelf_models.dart';
import '../../features/kuran/providers/kuran_providers.dart';
import '../../features/namaz_vakitleri/providers/prayer_providers.dart';
import '../../features/settings/providers/settings_provider.dart';
import '../../features/zikir/providers/zikir_providers.dart';
import '../providers/database_provider.dart';
import '../providers/tv_mode_provider.dart';
import 'cloud_sync_state.dart';

/// Buluttan yeni veri indiğinde tüm UI ve sayaç provider'larını yeniler.
class CloudSyncProviderInvalidator {
  CloudSyncProviderInvalidator._();

  static void invalidateAll(dynamic ref) {
    try {
      final effectiveRef = CloudSyncRefStore.resolveRef(ref);
      if (effectiveRef == null) return;

      for (final provider in <ProviderOrFamily>[
        databaseProvider,
        zikirListStreamProvider,
        selectedZikirIdProvider,
        hatimStatsProvider,
        hatimListStreamProvider,
        activeMukabeleHatimProvider,
        dailyGoalsStatusProvider,
        userProfileStreamProvider,
        userStreakStreamProvider,
        diamondCountProvider,
        goldCountProvider,
        kazaPrayersStreamProvider,
        kazaSummaryProvider,
        todayPrayersProvider,
      ]) {
        _safeInvalidate(effectiveRef, provider);
      }

      _runSafe(() {
        CloudSyncRefStore.safeRead(effectiveRef, badgeRefreshTriggerProvider.notifier)
            ?.state++;
      });
      _runSafe(() {
        CloudSyncRefStore.safeRead(effectiveRef, userSettingsProvider.notifier)
            ?.reloadSettings();
      });
      _runSafe(() {
        CloudSyncRefStore.safeRead(effectiveRef, islamicBookshelfProvider.notifier)
            ?.reloadFromPrefs();
      });
      _runSafe(() {
        CloudSyncRefStore.safeRead(effectiveRef, islamicBookAnnotationsProvider.notifier)
            ?.reloadFromPrefs();
      });
      _runSafe(() {
        CloudSyncRefStore.safeRead(effectiveRef, mukabeleSyncProvider.notifier)
            ?.reloadFromPrefs();
      });
      _runSafe(() {
        SharedPreferences.getInstance().then((prefs) {
          final syncedMushafPage = prefs.getInt('LastReadPage');
          if (syncedMushafPage != null && syncedMushafPage > 0) {
            CloudSyncRefStore.safeRead(effectiveRef, currentMushafPageProvider.notifier)
                ?.state = syncedMushafPage.clamp(1, 605);
          }
        });
      });

      debugPrint('[CloudSyncEngine] 🔄 Senkronizasyon sonrası tüm Riverpod UI sağlayıcıları yenilendi.');
    } catch (e) {
      debugPrint('[CloudSyncEngine] invalidateAllUiProviders error: $e');
    }
  }

  static void _safeInvalidate(dynamic effectiveRef, ProviderOrFamily provider) {
    try {
      if (effectiveRef is WidgetRef) {
        effectiveRef.invalidate(provider);
      } else if (effectiveRef is Ref) {
        effectiveRef.invalidate(provider);
      } else if (effectiveRef is ProviderContainer) {
        effectiveRef.invalidate(provider);
      }
    } catch (e) {
      debugPrint('[CloudSyncEngine] safeInvalidate notice: $e');
    }
  }

  static void _runSafe(void Function() action) {
    try {
      action();
    } catch (e) {
      debugPrint('[cloud_sync_provider_invalidator.dart] suppressed error: $e');
    }
  }
}
