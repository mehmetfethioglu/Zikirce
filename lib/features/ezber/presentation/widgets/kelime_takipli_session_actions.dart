import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/services/audio_download_service.dart';
import '../../../../core/services/audio_sync_service.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/ios_now_playing_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/session/session_providers.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../gamification/services/custom_badge_service.dart';
import '../../../kuran/presentation/widgets/add_custom_quran_badge_sheet.dart';
import 'kelime_takipli_completion_sheets.dart';

/// Session-level UI actions (now-playing sync, prefetch, downloads, surah completion).
class KelimeTakipliSessionActions {
  const KelimeTakipliSessionActions._();

  static void updateNowPlaying({
    required QuranAyatModel verse,
    required bool isPlayingBesmele,
    required bool isPlaying,
    required String screenTitle,
    required int durationMs,
    required int positionMs,
    required double speed,
  }) {
    final surahName = verse.sure?.sureNameTurkish ?? '${verse.sureId}. Sûre';
    IosNowPlayingService.updateNowPlaying(
      title: isPlayingBesmele
          ? 'Besmele-i Şerif ($surahName)'
          : '$surahName · ${verse.ayetId}. Âyet',
      subtitle: 'Zikirce • $screenTitle',
      isPlaying: isPlaying,
      durationMs: durationMs,
      positionMs: positionMs,
      speed: speed,
    );
  }

  static void prefetchUpcomingVerses(
    List<QuranAyatModel> verses,
    int fromVerseIndex,
  ) {
    for (int offset = 0; offset <= 3; offset++) {
      final idx = fromVerseIndex + offset;
      if (idx >= 0 && idx < verses.length) {
        final v = verses[idx];
        unawaited(
          AudioDownloadService.ensureVerseDownloaded(
            v.sureId,
            v.ayetId,
            pageId: v.page,
          ),
        );
      }
    }
  }

  static Future<bool> downloadScopeAudio(
    BuildContext context, {
    required List<QuranAyatModel> verses,
    required String screenTitle,
  }) async {
    final verseInfos = verses
        .map(
          (v) => VerseAudioInfo(
            pageId: v.page,
            surahId: v.sureId,
            ayahId: v.ayetId,
          ),
        )
        .toList();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$screenTitle Diyanet sesleri indiriliyor...'),
        duration: const Duration(seconds: 2),
      ),
    );
    final success = await AudioDownloadService().downloadVerses(
      verses: verseInfos,
      title: screenTitle,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Tüm Diyanet sesleri başarıyla indirildi.'
                : 'İndirme tamamlanamadı.',
          ),
          backgroundColor:
              success ? const Color(0xFF0D9488) : Colors.redAccent,
        ),
      );
    }
    return success;
  }

  static Future<bool> completeSurahSession(
    BuildContext context,
    WidgetRef ref, {
    required int targetSurahId,
  }) async {
    final surah = SurahDataProvider.surahs
        .where((s) => s.id == targetSurahId)
        .firstOrNull;
    if (surah == null) return false;

    final activeSession = ref.read(activeSessionProvider);
    final hasCustom = await CustomBadgeService.hasCustomBadgeForSurah(
      surah.id,
      activeSession.id,
    );
    const builtInIds = [18, 36, 48, 55, 56, 67, 78, 112, 113, 114];
    if (!hasCustom && !builtInIds.contains(surah.id) && context.mounted) {
      final shouldCreate = await showKelimeTakipliBadgePromptDialog(
        context,
        surahName: surah.name,
      );
      if (shouldCreate == true && context.mounted) {
        await AddCustomQuranBadgeSheet.show(
          context,
          initialSurahId: surah.id,
          onBadgeCreated: () =>
              ref.read(badgeRefreshTriggerProvider.notifier).state++,
        );
      }
    }
    if (!context.mounted) return false;
    HapticService.targetReached();
    final result = await ref
        .read(gamificationNotifierProvider)
        .recordSurahReadingCompleted(surah: surah);
    if (context.mounted) {
      await showKelimeTakipliCompletionSheet(
        context,
        surahName: surah.name,
        result: result,
      );
    }
    return true;
  }
}
