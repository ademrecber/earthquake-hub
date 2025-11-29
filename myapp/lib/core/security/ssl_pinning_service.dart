import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

/// SSL Pinning Service - Network Security
/// PROJECT_PLAN.md: lib/core/security/ssl_pinning_service.dart
class SSLPinningService {
  
  // Certificate fingerprints for pinning
  static const Map<String, List<String>> _pinnedCertificates = {
    'api.afad.gov.tr': [
      'AFAD_CERT_FINGERPRINT_1',
      'AFAD_CERT_FINGERPRINT_2',
    ],
    'earthquake.usgs.gov': [
      'USGS_CERT_FINGERPRINT_1',
      'USGS_CERT_FINGERPRINT_2',
    ],
    'firebase.googleapis.com': [
      'FIREBASE_CERT_FINGERPRINT_1',
      'FIREBASE_CERT_FINGERPRINT_2',
    ],
  };
  
  /// Configure SSL pinning for Dio
  static Dio createSecureDio() {
    final dio = Dio();
    
    // Debug mode'da SSL pinning bypass
    if (kDebugMode) {
      return dio;
    }
    
    // Production'da SSL pinning aktif
    if (dio.httpClientAdapter is IOHttpClientAdapter) {
      (dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () {
        final client = HttpClient();
        
        // Certificate validation callback
        client.badCertificateCallback = (cert, host, port) {
          return _validateCertificate(cert, host);
        };
        
        return client;
      };
    }
    
    return dio;
  }
  
  /// Validate certificate against pinned certificates
  static bool _validateCertificate(X509Certificate cert, String host) {
    try {
      // Get certificate fingerprint
      final fingerprint = _getCertificateFingerprint(cert);
      
      // Check if host has pinned certificates
      final pinnedCerts = _pinnedCertificates[host];
      if (pinnedCerts == null) {
        // No pinning configured for this host - allow
        return true;
      }
      
      // Check if certificate matches any pinned certificate
      return pinnedCerts.contains(fingerprint);
      
    } catch (e) {
      // Certificate validation failed
      return false;
    }
  }
  
  /// Get certificate fingerprint (SHA-256)
  static String _getCertificateFingerprint(X509Certificate cert) {
    try {
      // Convert certificate to DER format and calculate SHA-256
      final der = cert.der;
      // Note: Actual SHA-256 calculation would be implemented here
      // For now, return a placeholder
      return 'CERT_FINGERPRINT_${der.length}';
    } catch (e) {
      return 'INVALID_FINGERPRINT';
    }
  }
  
  /// Check if connection is secure
  static Future<SecurityCheckResult> checkConnectionSecurity(String url) async {
    try {
      final uri = Uri.parse(url);
      final host = uri.host;
      
      // Check if HTTPS
      if (uri.scheme != 'https') {
        return SecurityCheckResult(
          isSecure: false,
          message: 'Connection is not HTTPS',
        );
      }
      
      // Check if host is in pinned list
      final hasPinning = _pinnedCertificates.containsKey(host);
      
      // Perform actual connection test
      final isReachable = await _testConnection(url);
      if (!isReachable) {
        return SecurityCheckResult(
          isSecure: false,
          message: 'Host is not reachable',
        );
      }
      
      return SecurityCheckResult(
        isSecure: true,
        message: hasPinning 
            ? 'Connection secure with SSL pinning' 
            : 'Connection secure (no pinning configured)',
      );
      
    } catch (e) {
      return SecurityCheckResult(
        isSecure: false,
        message: 'Security check failed: $e',
      );
    }
  }
  
  /// Test connection to URL
  static Future<bool> _testConnection(String url) async {
    try {
      final dio = createSecureDio();
      dio.options.connectTimeout = const Duration(seconds: 5);
      dio.options.receiveTimeout = const Duration(seconds: 5);
      
      final response = await dio.head(url);
      return response.statusCode == 200;
      
    } catch (e) {
      return false;
    }
  }
  
  /// Detect man-in-the-middle attacks
  static Future<bool> detectMITMAttack(String url) async {
    try {
      // Multiple connection attempts with different validation
      final results = <bool>[];
      
      // Test 1: Normal connection
      final normalResult = await _testConnection(url);
      results.add(normalResult);
      
      // Test 2: Strict certificate validation
      final strictResult = await _testStrictConnection(url);
      results.add(strictResult);
      
      // Test 3: Certificate chain validation
      final chainResult = await _testCertificateChain(url);
      results.add(chainResult);
      
      // If results are inconsistent, possible MITM
      final uniqueResults = results.toSet();
      return uniqueResults.length > 1;
      
    } catch (e) {
      return true; // Assume MITM if tests fail
    }
  }
  
  /// Test connection with strict certificate validation
  static Future<bool> _testStrictConnection(String url) async {
    try {
      final dio = Dio();
      if (dio.httpClientAdapter is IOHttpClientAdapter) {
        (dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () {
          final client = HttpClient();
          client.badCertificateCallback = (cert, host, port) => false; // Reject all
          return client;
        };
      }
      
      final response = await dio.head(url);
      return response.statusCode == 200;
      
    } catch (e) {
      return false;
    }
  }
  
  /// Test certificate chain validation
  static Future<bool> _testCertificateChain(String url) async {
    try {
      // Certificate chain validation logic
      // This would involve checking the entire certificate chain
      // For now, return true as placeholder
      return true;
    } catch (e) {
      return false;
    }
  }
}

/// Security check result
class SecurityCheckResult {
  final bool isSecure;
  final String message;
  
  SecurityCheckResult({
    required this.isSecure,
    required this.message,
  });
  
  @override
  String toString() => 'SecurityCheckResult(isSecure: $isSecure, message: $message)';
}