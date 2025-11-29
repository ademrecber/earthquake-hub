import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class EarthquakeWaveAnimation extends StatelessWidget {
  final LatLng center;
  final AnimationController controller;
  final double magnitude;

  const EarthquakeWaveAnimation({
    super.key,
    required this.center,
    required this.controller,
    required this.magnitude,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return CustomPaint(
          painter: WavePainter(
            center: center,
            animationValue: controller.value,
            magnitude: magnitude,
          ),
          size: Size.infinite,
        );
      },
    );
  }
}

class WavePainter extends CustomPainter {
  final LatLng center;
  final double animationValue;
  final double magnitude;

  WavePainter({
    required this.center,
    required this.animationValue,
    required this.magnitude,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Büyüklüğe göre renk
    Color waveColor;
    if (magnitude >= 6.0) {
      waveColor = Colors.red;
    } else if (magnitude >= 4.0) {
      waveColor = Colors.orange;
    } else {
      waveColor = Colors.yellow;
    }

    // 3 dalga çemberi
    for (int i = 0; i < 3; i++) {
      final delay = i * 0.3;
      final waveProgress = (animationValue + delay) % 1.0;
      
      if (waveProgress > 0) {
        final radius = waveProgress * magnitude * 50; // Dalga yarıçapı
        final opacity = (1.0 - waveProgress) * 0.8;
        
        paint.color = waveColor.withValues(alpha: opacity);
        
        // Harita koordinatlarını ekran koordinatlarına çevir
        // Bu basit bir implementasyon - gerçekte projection gerekir
        final centerX = size.width * 0.5;
        final centerY = size.height * 0.5;
        
        canvas.drawCircle(
          Offset(centerX, centerY),
          radius,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(WavePainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
           oldDelegate.magnitude != magnitude;
  }
}