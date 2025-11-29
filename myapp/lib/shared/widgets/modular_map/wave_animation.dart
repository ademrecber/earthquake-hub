import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class WaveAnimation extends StatefulWidget {
  final LatLng center;
  final double magnitude;
  final VoidCallback? onAnimationComplete;

  const WaveAnimation({
    super.key,
    required this.center,
    required this.magnitude,
    this.onAnimationComplete,
  });

  @override
  State<WaveAnimation> createState() => _WaveAnimationState();
}

class _WaveAnimationState extends State<WaveAnimation>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  Set<Circle> _waveCircles = {};

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(seconds: (widget.magnitude * 2).round()),
      vsync: this,
    );
    
    _animation = Tween<double>(
      begin: 0.0,
      end: widget.magnitude * 50, // Büyüklüğe göre dalga genişliği
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    _animation.addListener(_updateWaves);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onAnimationComplete?.call();
      }
    });

    _startAnimation();
  }

  void _startAnimation() {
    _controller.forward();
  }

  void _updateWaves() {
    setState(() {
      _waveCircles = _createWaveCircles();
    });
  }

  Set<Circle> _createWaveCircles() {
    final radius = _animation.value * 1000; // km to meters
    final opacity = 1.0 - (_animation.value / (widget.magnitude * 50));
    
    if (radius <= 0 || opacity <= 0) return {};

    return {
      Circle(
        circleId: const CircleId('wave_1'),
        center: widget.center,
        radius: radius,
        fillColor: Colors.red.withValues(alpha: opacity * 0.2),
        strokeColor: Colors.red.withValues(alpha: opacity * 0.5),
        strokeWidth: 3,
      ),
      if (radius > 10000) // İkinci dalga
        Circle(
          circleId: const CircleId('wave_2'),
          center: widget.center,
          radius: radius * 0.7,
          fillColor: Colors.orange.withValues(alpha: opacity * 0.3),
          strokeColor: Colors.orange.withValues(alpha: opacity * 0.6),
          strokeWidth: 2,
        ),
    };
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink(); // Invisible widget, sadece circles döndürür
  }

  Set<Circle> get waveCircles => _waveCircles;
  

}