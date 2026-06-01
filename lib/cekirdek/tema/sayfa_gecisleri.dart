import 'package:flutter/material.dart';

class SayfaGecisi {
  static Route<T> olustur<T>(Widget sayfa) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => sayfa,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const curve = Curves.easeOutCubic;

        var fadeTween = Tween<double>(begin: 0.0, end: 1.0).chain(
          CurveTween(curve: curve),
        );
        var scaleTween = Tween<double>(begin: 0.95, end: 1.0).chain(
          CurveTween(curve: curve),
        );
        var slideTween = Tween<Offset>(
          begin: const Offset(0.04, 0.0),
          end: Offset.zero,
        ).chain(CurveTween(curve: curve));

        return FadeTransition(
          opacity: animation.drive(fadeTween),
          child: ScaleTransition(
            scale: animation.drive(scaleTween),
            child: SlideTransition(
              position: animation.drive(slideTween),
              child: child,
            ),
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 400),
      reverseTransitionDuration: const Duration(milliseconds: 300),
    );
  }
}
