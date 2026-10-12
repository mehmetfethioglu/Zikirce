import 'package:flutter/foundation.dart';
import 'package:lugat/core/services/local_data_service.dart';
import 'package:lugat/core/services/supabase_service.dart';
import 'package:lugat/features/word_wheel/models/puzzle_category_model.dart';
import 'package:lugat/features/word_wheel/models/word_puzzle_model.dart';

class SupabasePuzzleService {
  static final SupabasePuzzleService instance = SupabasePuzzleService._internal();
  SupabasePuzzleService._internal();

  /// 🎴 Supabase'den Kategori Deste Kartlarını Çeker (Hata durumunda yerel varsayılanlara döner)
  Future<List<PuzzleCategory>> fetchCategories() async {
    final client = SupabaseService.instance.client;
    if (client != null) {
      try {
        final response = await client
            .from('puzzle_categories')
            .select()
            .eq('is_active', true)
            .order('sort_order', ascending: true);

        if (response.isNotEmpty) {
          final categories = (response as List)
              .map((item) => PuzzleCategory.fromJson(Map<String, dynamic>.from(item)))
              .toList();
          debugPrint('🟢 Supabase: ${categories.length} adet kategori kartı başarıyla yüklendi.');
          return categories;
        } else {
          debugPrint('⚠️ Supabase: "puzzle_categories" tablosundan 0 satır döndü (RLS politikalarını veya is_active değerini kontrol edin).');
        }
      } catch (e) {
        debugPrint('⚠️ Supabase kategori kartları çekilemedi, varsayılanlara dönülüyor: $e');
      }
    } else {
      debugPrint('ℹ️ Supabase istemcisi bağlı değil, yerel kategoriler kullanılıyor.');
    }
    return PuzzleCategory.defaultCategories;
  }

  /// 🧩 Supabase'den Bulmaca Seviyelerini Çeker (Hata durumunda yerel JSON'a döner)
  Future<List<WordPuzzleLevel>> fetchLevels() async {
    final client = SupabaseService.instance.client;
    if (client != null) {
      try {
        final response = await client
            .from('puzzle_levels')
            .select()
            .eq('is_active', true)
            .order('id', ascending: true);

        if (response.isNotEmpty) {
          final levels = (response as List)
              .map((item) => WordPuzzleLevel.fromJson(Map<String, dynamic>.from(item)))
              .toList();
          debugPrint('🟢 Supabase: ${levels.length} adet bulmaca seviyesi başarıyla yüklendi.');
          return levels;
        } else {
          debugPrint('⚠️ Supabase: "puzzle_levels" tablosundan 0 satır döndü (RLS okuma iznini veya is_active=true şartını kontrol edin).');
        }
      } catch (e) {
        debugPrint('⚠️ Supabase seviyeleri çekilemedi, yerel dosyalara dönülüyor: $e');
      }
    } else {
      debugPrint('ℹ️ Supabase istemcisi bağlı değil, yerel JSON seviyeleri yükleniyor.');
    }

    // Yerel JSON yedeği
    final rawLevels = await LocalDataService.loadWordLevels();
    return rawLevels
        .map((json) => WordPuzzleLevel.fromJson(Map<String, dynamic>.from(json as Map)))
        .toList();
  }

  /// 💾 Kullanıcının Bulmaca İlerlemesini Supabase'e Senkronize Eder
  Future<void> saveUserLevelProgress({
    required int levelId,
    required String categoryName,
    required bool isCompleted,
    required Set<int> solvedWordIds,
    int timeSpentSeconds = 0,
    int coinsEarned = 0,
    int gemsEarned = 0,
  }) async {
    final client = SupabaseService.instance.client;
    final userId = SupabaseService.instance.currentUserId;

    if (client != null && userId != null) {
      try {
        await client.from('user_puzzle_progress').upsert({
          'user_id': userId,
          'level_id': levelId,
          'category_id': _slugifyCategory(categoryName),
          'is_completed': isCompleted,
          'solved_word_ids': solvedWordIds.toList(),
          'time_spent_seconds': timeSpentSeconds,
          'coins_earned': coinsEarned,
          'gems_earned': gemsEarned,
          'completed_at': isCompleted ? DateTime.now().toIso8601String() : null,
          'updated_at': DateTime.now().toIso8601String(),
        }, onConflict: 'user_id,level_id');
        debugPrint('☁️ Supabase: Seviye $levelId ilerlemesi senkronize edildi.');
      } catch (e) {
        debugPrint('⚠️ Supabase ilerleme kaydetme hatası: $e');
      }
    }
  }

  /// 📥 Kullanıcının Bulut İlerlemesini Çeker
  Future<Map<String, dynamic>> fetchUserCloudProgress() async {
    final client = SupabaseService.instance.client;
    final userId = SupabaseService.instance.currentUserId;

    final completedLevelIds = <int>{};
    final solvedWordsPerLevel = <int, Set<int>>{};

    if (client != null && userId != null) {
      try {
        final response = await client
            .from('user_puzzle_progress')
            .select('level_id, is_completed, solved_word_ids')
            .eq('user_id', userId);

        for (final row in response as List) {
          final levelId = (row['level_id'] as num).toInt();
          final isCompleted = row['is_completed'] as bool? ?? false;
          final solvedWords = (row['solved_word_ids'] as List<dynamic>?)
                  ?.map((e) => (e as num).toInt())
                  .toSet() ??
              {};

          if (isCompleted) {
            completedLevelIds.add(levelId);
          }
          if (solvedWords.isNotEmpty) {
            solvedWordsPerLevel[levelId] = solvedWords;
          }
        }
      } catch (e) {
        debugPrint('⚠️ Supabase bulut ilerleme çekme hatası: $e');
      }
    }

    return {
      'completedLevelIds': completedLevelIds,
      'solvedWordsPerLevel': solvedWordsPerLevel,
    };
  }

  String _slugifyCategory(String title) {
    return title
        .toLowerCase()
        .replaceAll(' ', '_')
        .replaceAll('ç', 'c')
        .replaceAll('ğ', 'g')
        .replaceAll('ı', 'i')
        .replaceAll('ö', 'o')
        .replaceAll('ş', 's')
        .replaceAll('ü', 'u')
        .replaceAll('&', '')
        .replaceAll('__', '_');
  }
}
