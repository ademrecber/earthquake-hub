import 'dart:io';
import 'package:flutter/foundation.dart';

/// App Security Service - Root/Jailbreak Detection
/// PROJECT_PLAN.md: lib/core/security/app_security_service.dart
class AppSecurityService {
  
  /// Ana güvenlik kontrolü
  static Future<SecurityResult> checkSecurity() async {
    try {
      // Debug mode'da tüm kontroller geçer
      if (kDebugMode) {
        return SecurityResult(
          isSecure: true,
          message: 'Debug mode - security checks bypassed',
        );
      }
      
      // Root/Jailbreak kontrolü
      final isRooted = await _checkRootJailbreak();
      if (isRooted) {
        return SecurityResult(
          isSecure: false,
          message: 'Device is rooted/jailbroken - security risk detected',
        );
      }
      
      // Emulator kontrolü (production'da)
      final isEmulator = await _checkEmulator();
      if (isEmulator) {
        return SecurityResult(
          isSecure: false,
          message: 'Emulator detected - not allowed in production',
        );
      }
      
      return SecurityResult(
        isSecure: true,
        message: 'Device security validated',
      );
      
    } catch (e) {
      return SecurityResult(
        isSecure: false,
        message: 'Security check failed: $e',
      );
    }
  }
  
  /// Root/Jailbreak detection
  static Future<bool> _checkRootJailbreak() async {
    try {
      if (Platform.isAndroid) {
        return await _checkAndroidRoot();
      } else if (Platform.isIOS) {
        return await _checkIOSJailbreak();
      }
      return false;
    } catch (e) {
      return false;
    }
  }
  
  /// Android root detection
  static Future<bool> _checkAndroidRoot() async {
    final rootIndicators = [
      '/system/app/Superuser.apk',
      '/sbin/su',
      '/system/bin/su',
      '/system/xbin/su',
      '/data/local/xbin/su',
      '/data/local/bin/su',
      '/system/sd/xbin/su',
      '/system/bin/failsafe/su',
      '/data/local/su',
      '/su/bin/su',
    ];
    
    for (final path in rootIndicators) {
      try {
        if (await File(path).exists()) {
          return true;
        }
      } catch (e) {
        // File access denied - continue checking
      }
    }
    
    return false;
  }
  
  /// iOS jailbreak detection
  static Future<bool> _checkIOSJailbreak() async {
    final jailbreakIndicators = [
      '/Applications/Cydia.app',
      '/Library/MobileSubstrate/MobileSubstrate.dylib',
      '/bin/bash',
      '/usr/sbin/sshd',
      '/etc/apt',
      '/private/var/lib/apt/',
      '/private/var/lib/cydia',
      '/private/var/mobile/Library/SBSettings/Themes',
      '/Library/MobileSubstrate/DynamicLibraries/Veency.plist',
      '/private/var/stash',
    ];
    
    for (final path in jailbreakIndicators) {
      try {
        if (await File(path).exists()) {
          return true;
        }
      } catch (e) {
        // File access denied - continue checking
      }
    }
    
    return false;
  }
  
  /// Emulator detection
  static Future<bool> _checkEmulator() async {
    try {
      if (Platform.isAndroid) {
        return await _checkAndroidEmulator();
      } else if (Platform.isIOS) {
        return await _checkIOSSimulator();
      }
      return false;
    } catch (e) {
      return false;
    }
  }
  
  /// Android emulator detection
  static Future<bool> _checkAndroidEmulator() async {
    final emulatorFiles = [
      '/dev/socket/qemud',
      '/system/lib/libc_malloc_debug_qemu.so',
      '/sys/qemu_trace',
      '/system/bin/qemu-props',
    ];
    
    for (final file in emulatorFiles) {
      try {
        if (await File(file).exists()) {
          return true;
        }
      } catch (e) {
        // Continue checking
      }
    }
    
    return false;
  }
  
  /// iOS simulator detection
  static Future<bool> _checkIOSSimulator() async {
    try {
      final result = await Process.run('uname', ['-m']);
      final architecture = result.stdout.toString().trim();
      
      if (architecture.contains('x86') || architecture.contains('i386')) {
        return true;
      }
    } catch (e) {
      // Process execution failed
    }
    
    return false;
  }
}

/// Security check result
class SecurityResult {
  final bool isSecure;
  final String message;
  
  SecurityResult({
    required this.isSecure,
    required this.message,
  });
  
  @override
  String toString() => 'SecurityResult(isSecure: $isSecure, message: $message)';
}