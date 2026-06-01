import 'package:flutter/material.dart';
import 'uygulama_renkleri.dart';

class GlassKart extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double blur; // Kept for signature compatibility but unused
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? borderColor;
  final List<Color>? backgroundGradients;
  final BoxShadow? customShadow;

  const GlassKart({
    super.key,
    required this.child,
    this.borderRadius = 24.0,
    this.blur = 15.0,
    this.padding = const EdgeInsets.all(16.0),
    this.margin,
    this.borderColor,
    this.backgroundGradients,
    this.customShadow,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? UygulamaRenkleri.glassKenarlik,
          width: 1.2,
        ),
        boxShadow: [
          customShadow ??
              BoxShadow(
                color: UygulamaRenkleri.glassGolgeler,
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
        ],
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: backgroundGradients ??
              [
                const Color(0xFF161524),
                const Color(0xFF0F0E18),
              ],
        ),
      ),
      child: child,
    );
  }
}
