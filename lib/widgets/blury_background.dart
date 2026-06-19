import 'dart:ui';
import 'package:flutter/material.dart';

class BlurGradientBackground extends StatelessWidget {
  final Widget child;
  final double blurAmount;

  const BlurGradientBackground({
    super.key,
    required this.child,
    this.blurAmount = 45.0,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 🌌 Layer 1: Deep Nebula Base
        Container(color: const Color(0xFF08080A)),
        
        // 💫 Animated-style Fluid Glows
        _buildGlow(Alignment(-1.2, -0.8), const Color(0xFF6200EA), 1.8), // Purple
        _buildGlow(Alignment(1.2, 0.8), const Color(0xFF00BFA5), 1.8),  // Teal
        _buildGlow(Alignment(0.0, -1.2), const Color(0xFFD500F9), 1.5), // Pinkish
        _buildGlow(Alignment(-0.8, 1.2), const Color(0xFF2962FF), 1.5), // Blue
        
        // 🌫️ Layer 2: Ultra-Smooth Frosted Blur & Glass Tint
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurAmount, sigmaY: blurAmount),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.25),
              backgroundBlendMode: BlendMode.darken,
            ),
          ),
        ),

        // 🧱 Layer 3: Main UI
        child,
      ],
    );
  }

  Widget _buildGlow(Alignment alignment, Color color, double radius) {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: alignment,
            radius: radius,
            colors: [
              color.withValues(alpha: 0.4),
              Colors.transparent,
            ],
            stops: const [0.0, 0.7],
          ),
        ),
      ),
    );
  }
}
