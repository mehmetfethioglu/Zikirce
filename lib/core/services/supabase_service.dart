import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseService instance = SupabaseService._internal();

  SupabaseService._internal();

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  /// Supabase İstemcisine güvenli erişim
  SupabaseClient? get client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  bool get isConfigured => client != null;

  /// Supabase bağlantısını başlatma metodu.
  /// URL ve AnonKey parametre olarak verilebilir veya buradaki sabitlerden okunabilir.
  Future<void> initialize({
    String? url,
    String? anonKey,
  }) async {
    final supabaseUrl = url ?? const String.fromEnvironment('SUPABASE_URL', defaultValue: '');
    final supabaseAnonKey = anonKey ?? const String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

    if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
      try {
        await Supabase.initialize(
          url: supabaseUrl,
          anonKey: supabaseAnonKey,
        );
        _isInitialized = true;
        debugPrint('🟢 Supabase başarıyla bağlandı.');
      } catch (e) {
        debugPrint('⚠️ Supabase başlatılırken hata: $e');
      }
    } else {
      debugPrint('ℹ️ Supabase URL ve Anon Key tanımlanmadı, yerel/çevrimdışı mod devrede.');
    }
  }

  /// Anonim oturum açma veya mevcut kullanıcı ID'sini getirme
  Future<String> signInAnonymously() async {
    final c = client;
    if (c == null) return 'guest_user_local';
    try {
      if (c.auth.currentSession == null) {
        final res = await c.auth.signInAnonymously();
        return res.user?.id ?? 'guest_user_local';
      }
      return c.auth.currentUser?.id ?? 'guest_user_local';
    } catch (e) {
      debugPrint('Supabase anon auth fallback: $e');
      return 'guest_user_local';
    }
  }

  /// Kullanıcı ID'si
  String? get currentUserId => client?.auth.currentUser?.id;
}
