import 'package:flutter/material.dart';
import 'dart:math' as math;

class InsanVucuduWidget extends StatefulWidget {
  final Map<String, double> kasEtkisi;

  const InsanVucuduWidget({super.key, required this.kasEtkisi});

  @override
  State<InsanVucuduWidget> createState() => _InsanVucuduWidgetState();
}

class _InsanVucuduWidgetState extends State<InsanVucuduWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _animation = Tween<double>(begin: 0.0, end: math.pi).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    if (_isArkaGerekli(widget.kasEtkisi)) {
      _controller.value = _controller.upperBound;
    }
  }

  @override
  void didUpdateWidget(covariant InsanVucuduWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    bool wasBack = _isArkaGerekli(oldWidget.kasEtkisi);
    bool isBack = _isArkaGerekli(widget.kasEtkisi);

    if (isBack && !wasBack) {
      _controller.forward();
    } else if (!isBack && wasBack) {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _isArkaGerekli(Map<String, double> etki) {
    if (etki.isEmpty) return false;
    String maxKas = '';
    double maxDeger = -1.0;
    etki.forEach((kas, deger) {
      if (deger > maxDeger) {
        maxDeger = deger;
        maxKas = kas;
      }
    });
    return ['Sırt', 'Triceps', 'Kalf'].contains(maxKas);
  }

  Color _renkBelirle(String kasAdi) {
    double oran = widget.kasEtkisi[kasAdi] ?? 0.0;
    if (oran >= 0.8) return Colors.red;
    if (oran >= 0.5) return Colors.orange;
    if (oran >= 0.2) return Colors.yellow;
    return Colors.grey.withValues(alpha: 0.3);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        bool showBack = _animation.value > (math.pi / 2);
        
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(_animation.value),
          child: showBack
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()..rotateY(math.pi),
                  child: AspectRatio(
                    aspectRatio: 0.6,
                    child: CustomPaint(
                      painter: ArkaVucutRessami(
                        sirtRenk: _renkBelirle('Sırt'),
                        tricepsRenk: _renkBelirle('Triceps'),
                        kalfRenk: _renkBelirle('Kalf'),
                        bacakArkaRenk: _renkBelirle('Üst Bacak'), // Arka bacak
                      ),
                    ),
                  ),
                )
              : AspectRatio(
                  aspectRatio: 0.6,
                  child: CustomPaint(
                    painter: OnVucutRessami(
                      bicepsRenk: _renkBelirle('Biceps'),
                      karinRenk: _renkBelirle('Karın'),
                      altGogusRenk: _renkBelirle('Alt Göğüs'),
                      ustGogusRenk: _renkBelirle('Üst Göğüs'),
                      ustBacakRenk: _renkBelirle('Üst Bacak'),
                    ),
                  ),
                ),
        );
      },
    );
  }
}

// Ortak Çizim Fonksiyonları
mixin VucutCizimAraclari {
  void cizSimetrikSekil(Canvas canvas, Size size, Path solPath, Color renk) {
    final paint = Paint()..color = renk..style = PaintingStyle.fill;
    final border = Paint()..color = Colors.white.withValues(alpha: 0.4)..style = PaintingStyle.stroke..strokeWidth = 1.5;

    // Sol
    canvas.drawPath(solPath, paint);
    canvas.drawPath(solPath, border);

    // Sağ (Mirror)
    canvas.save();
    canvas.translate(size.width, 0);
    canvas.scale(-1, 1);
    canvas.drawPath(solPath, paint);
    canvas.drawPath(solPath, border);
    canvas.restore();
  }

  void cizMerkezSekil(Canvas canvas, Path path, Color renk) {
    final paint = Paint()..color = renk..style = PaintingStyle.fill;
    final border = Paint()..color = Colors.white.withValues(alpha: 0.4)..style = PaintingStyle.stroke..strokeWidth = 1.5;
    canvas.drawPath(path, paint);
    canvas.drawPath(path, border);
  }
  
  void cizKafaVeBoyun(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final baseColor = Colors.grey.withValues(alpha: 0.3);
    
    // Boyun
    final boyun = Path()
      ..moveTo(w * 0.43, h * 0.16)
      ..lineTo(w * 0.57, h * 0.16)
      ..lineTo(w * 0.55, h * 0.22)
      ..lineTo(w * 0.45, h * 0.22)
      ..close();
    cizMerkezSekil(canvas, boyun, baseColor);

    // Kafa
    final kafa = Path()
      ..addOval(Rect.fromCenter(center: Offset(w * 0.5, h * 0.1), width: w * 0.25, height: h * 0.12));
    cizMerkezSekil(canvas, kafa, baseColor);
  }
}

class OnVucutRessami extends CustomPainter with VucutCizimAraclari {
  final Color bicepsRenk;
  final Color karinRenk;
  final Color altGogusRenk;
  final Color ustGogusRenk;
  final Color ustBacakRenk;

  OnVucutRessami({
    required this.bicepsRenk,
    required this.karinRenk,
    required this.altGogusRenk,
    required this.ustGogusRenk,
    required this.ustBacakRenk,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final defaultColor = Colors.grey.withValues(alpha: 0.3);

    // 1. Omuzlar (Gri)
    final solOmuz = Path()..addOval(Rect.fromLTRB(w*0.18, h*0.2, w*0.35, h*0.28));
    cizSimetrikSekil(canvas, size, solOmuz, defaultColor);

    // 2. Üst Göğüs
    final ustGogus = Path()
      ..moveTo(w*0.32, h*0.21)
      ..quadraticBezierTo(w*0.5, h*0.25, w*0.68, h*0.21)
      ..lineTo(w*0.7, h*0.28)
      ..quadraticBezierTo(w*0.5, h*0.32, w*0.3, h*0.28)
      ..close();
    cizMerkezSekil(canvas, ustGogus, ustGogusRenk);

    // 3. Alt Göğüs
    final altGogus = Path()
      ..moveTo(w*0.3, h*0.28)
      ..quadraticBezierTo(w*0.5, h*0.32, w*0.7, h*0.28)
      ..lineTo(w*0.68, h*0.35)
      ..quadraticBezierTo(w*0.5, h*0.38, w*0.32, h*0.35)
      ..close();
    cizMerkezSekil(canvas, altGogus, altGogusRenk);

    // 4. Karın
    final karin = Path()
      ..moveTo(w*0.35, h*0.36)
      ..lineTo(w*0.65, h*0.36)
      ..lineTo(w*0.6, h*0.55)
      ..lineTo(w*0.4, h*0.55)
      ..close();
    cizMerkezSekil(canvas, karin, karinRenk);
    
    // Karın çizgileri (6 pack detayı)
    final karinCizgiPaint = Paint()..color = Colors.black.withValues(alpha: 0.2)..style = PaintingStyle.stroke..strokeWidth = 2;
    canvas.drawLine(Offset(w*0.5, h*0.36), Offset(w*0.5, h*0.55), karinCizgiPaint);
    canvas.drawLine(Offset(w*0.4, h*0.42), Offset(w*0.6, h*0.42), karinCizgiPaint);
    canvas.drawLine(Offset(w*0.4, h*0.48), Offset(w*0.6, h*0.48), karinCizgiPaint);

    // 5. Biceps
    final solBiceps = Path()
      ..addOval(Rect.fromCenter(center: Offset(w*0.22, h*0.34), width: w*0.12, height: h*0.12));
    cizSimetrikSekil(canvas, size, solBiceps, bicepsRenk);

    // Ön Kol (Gri)
    final solOnKol = Path()
      ..addOval(Rect.fromCenter(center: Offset(w*0.15, h*0.48), width: w*0.08, height: h*0.14));
    cizSimetrikSekil(canvas, size, solOnKol, defaultColor);

    // 6. Üst Bacak (Quads)
    final solUstBacak = Path()
      ..moveTo(w*0.48, h*0.56)
      ..quadraticBezierTo(w*0.28, h*0.58, w*0.28, h*0.7)
      ..lineTo(w*0.35, h*0.78)
      ..lineTo(w*0.48, h*0.72)
      ..close();
    cizSimetrikSekil(canvas, size, solUstBacak, ustBacakRenk);

    // Alt Bacak (Kalf ön yüz, gri)
    final solAltBacak = Path()
      ..moveTo(w*0.36, h*0.79)
      ..lineTo(w*0.45, h*0.73)
      ..lineTo(w*0.45, h*0.95)
      ..lineTo(w*0.36, h*0.95)
      ..close();
    cizSimetrikSekil(canvas, size, solAltBacak, defaultColor);

    cizKafaVeBoyun(canvas, size);
  }

  @override
  bool shouldRepaint(covariant OnVucutRessami oldDelegate) => true;
}

class ArkaVucutRessami extends CustomPainter with VucutCizimAraclari {
  final Color sirtRenk;
  final Color tricepsRenk;
  final Color kalfRenk;
  final Color bacakArkaRenk;

  ArkaVucutRessami({
    required this.sirtRenk,
    required this.tricepsRenk,
    required this.kalfRenk,
    required this.bacakArkaRenk,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final defaultColor = Colors.grey.withValues(alpha: 0.3);

    // 1. Sırt (Kanatlar ve Merkez)
    final sirt = Path()
      ..moveTo(w*0.2, h*0.22)
      ..lineTo(w*0.8, h*0.22)
      ..quadraticBezierTo(w*0.9, h*0.35, w*0.65, h*0.45)
      ..lineTo(w*0.35, h*0.45)
      ..quadraticBezierTo(w*0.1, h*0.35, w*0.2, h*0.22)
      ..close();
    cizMerkezSekil(canvas, sirt, sirtRenk);

    // Bel/Kalça (Gri)
    final kalca = Path()
      ..moveTo(w*0.35, h*0.45)
      ..lineTo(w*0.65, h*0.45)
      ..lineTo(w*0.7, h*0.56)
      ..lineTo(w*0.3, h*0.56)
      ..close();
    cizMerkezSekil(canvas, kalca, defaultColor);

    // 2. Triceps
    final solTriceps = Path()
      ..addOval(Rect.fromCenter(center: Offset(w*0.15, h*0.32), width: w*0.1, height: h*0.14));
    cizSimetrikSekil(canvas, size, solTriceps, tricepsRenk);

    // Arka Ön Kol (Gri)
    final solOnKol = Path()
      ..addOval(Rect.fromCenter(center: Offset(w*0.1, h*0.46), width: w*0.08, height: h*0.14));
    cizSimetrikSekil(canvas, size, solOnKol, defaultColor);

    // 3. Arka Bacak (Hamstring)
    final solArkaBacak = Path()
      ..moveTo(w*0.48, h*0.57)
      ..lineTo(w*0.32, h*0.57)
      ..lineTo(w*0.32, h*0.75)
      ..lineTo(w*0.45, h*0.75)
      ..close();
    cizSimetrikSekil(canvas, size, solArkaBacak, bacakArkaRenk);

    // 4. Kalf (Calf)
    final solKalf = Path()
      ..moveTo(w*0.32, h*0.76)
      ..quadraticBezierTo(w*0.25, h*0.85, w*0.35, h*0.95)
      ..lineTo(w*0.45, h*0.95)
      ..lineTo(w*0.45, h*0.76)
      ..close();
    cizSimetrikSekil(canvas, size, solKalf, kalfRenk);

    cizKafaVeBoyun(canvas, size);
  }

  @override
  bool shouldRepaint(covariant ArkaVucutRessami oldDelegate) => true;
}
