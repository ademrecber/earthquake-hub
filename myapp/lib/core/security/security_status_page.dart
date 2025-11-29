import 'package:flutter/material.dart';
import 'app_security_service.dart';
import 'signature_validator.dart';
import 'ssl_pinning_service.dart';

/// Security Status Page - Debug ve monitoring için
/// PROJECT_PLAN.md: Security monitoring
class SecurityStatusPage extends StatefulWidget {
  const SecurityStatusPage({super.key});

  @override
  State<SecurityStatusPage> createState() => _SecurityStatusPageState();
}

class _SecurityStatusPageState extends State<SecurityStatusPage> {
  SecurityResult? _securityResult;
  ValidationResult? _signatureResult;
  SecurityCheckResult? _sslResult;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _runSecurityChecks();
  }

  Future<void> _runSecurityChecks() async {
    if (!mounted) return;
    
    setState(() => _isLoading = true);

    try {
      // Security check
      final securityResult = await AppSecurityService.checkSecurity();
      
      // Signature validation
      final signatureResult = await SignatureValidator.validateSignature();
      
      // SSL check
      final sslResult = await SSLPinningService.checkConnectionSecurity(
        'https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/all_hour.geojson'
      );

      if (!mounted) return;
      
      setState(() {
        _securityResult = securityResult;
        _signatureResult = signatureResult;
        _sslResult = sslResult;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Security Status'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _runSecurityChecks,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSecurityCard(
                    'Device Security',
                    _securityResult?.isSecure ?? false,
                    _securityResult?.message ?? 'Not checked',
                    Icons.security,
                  ),
                  const SizedBox(height: 16),
                  _buildSecurityCard(
                    'App Signature',
                    _signatureResult?.isValid ?? false,
                    _signatureResult?.message ?? 'Not checked',
                    Icons.verified_user,
                  ),
                  const SizedBox(height: 16),
                  _buildSecurityCard(
                    'SSL Security',
                    _sslResult?.isSecure ?? false,
                    _sslResult?.message ?? 'Not checked',
                    Icons.https,
                  ),
                  const SizedBox(height: 24),
                  _buildSecurityActions(),
                ],
              ),
            ),
    );
  }

  Widget _buildSecurityCard(String title, bool isSecure, String message, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: isSecure ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Icon(
                  isSecure ? Icons.check_circle : Icons.error,
                  color: isSecure ? Colors.green : Colors.red,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityActions() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Security Actions',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _runSecurityChecks,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh Security Status'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _testTamperingDetection,
                icon: const Icon(Icons.bug_report),
                label: const Text('Test Tampering Detection'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _testMITMDetection,
                icon: const Icon(Icons.network_check),
                label: const Text('Test MITM Detection'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _testTamperingDetection() async {
    try {
      final isTampered = await SignatureValidator.detectTampering();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isTampered 
                ? 'Tampering detected!' 
                : 'No tampering detected',
            ),
            backgroundColor: isTampered ? Colors.red : Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tampering test failed: $e'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  Future<void> _testMITMDetection() async {
    try {
      final isMITM = await SSLPinningService.detectMITMAttack(
        'https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/all_hour.geojson'
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isMITM 
                ? 'MITM attack detected!' 
                : 'No MITM attack detected',
            ),
            backgroundColor: isMITM ? Colors.red : Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('MITM test failed: $e'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }
}