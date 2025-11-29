// Supabase Configuration
// GÜVENLİK: API key'ler .env dosyasından okunuyor (gitignore'da)

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';

class SupabaseConfig {
  /// Supabase Project URL (.env dosyasından)
  static String get supabaseUrl {
    final url = dotenv.env['SUPABASE_URL'];
    if (url == null || url.isEmpty) {
      if (kDebugMode) {
        print('⚠️ SUPABASE_URL not found in .env file!');
      }
      throw Exception('SUPABASE_URL not configured. Check .env file.');
    }
    return url;
  }
  
  /// Supabase Anon Key (.env dosyasından)
  /// NOT: Bu key public'tir ve browser'da güvenlidir (RLS ile korumalı)
  static String get supabaseAnonKey {
    final key = dotenv.env['SUPABASE_ANON_KEY'];
    if (key == null || key.isEmpty) {
      if (kDebugMode) {
        print('⚠️ SUPABASE_ANON_KEY not found in .env file!');
      }
      throw Exception('SUPABASE_ANON_KEY not configured. Check .env file.');
    }
    return key;
  }
  
  /// Config yüklendi mi kontrol et
  static bool get isConfigured {
    try {
      return supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}

