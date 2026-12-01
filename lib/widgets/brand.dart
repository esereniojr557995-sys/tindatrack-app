import 'package:flutter/material.dart';
import 'package:tindatrack/utils/format.dart';

/// A card with the brand gradient and soft decorative circles.
class GradientCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;

  const GradientCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
  });

  Widget _circle(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            shape: BoxShape.circle, color: Colors.white.withValues(alpha: alpha)),
      );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: brandGradient),
        child: Stack(children: [
          Positioned(right: -36, top: -36, child: _circle(150, 0.07)),
          Positioned(left: -30, bottom: -50, child: _circle(120, 0.05)),
          Padding(padding: padding, child: child),
        ]),
      ),
    );
  }
}

/// The Tindatrack shop logo in a rounded tile. Falls back to an icon if the
/// image asset is not registered in pubspec.yaml.
class BrandLogo extends StatelessWidget {
  final double size;
  const BrandLogo({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.3),
        child: OverflowBox(
          maxWidth: size * 2,
          maxHeight: size * 2,
          child: Image.asset(
            'assets/icon/icon_foreground.png',
            width: size * 1.9,
            height: size * 1.9,
            errorBuilder: (_, _, _) =>
                Icon(Icons.storefront, size: size * 0.55, color: Colors.white),
          ),
        ),
      ),
    );
  }
}