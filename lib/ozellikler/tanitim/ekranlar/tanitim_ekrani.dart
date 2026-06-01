import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../kimlik_dogrulama/ekranlar/kayit_ekrani.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../../cekirdek/tema/glass_kart.dart';
import '../../../cekirdek/tema/sayfa_gecisleri.dart';

class TanitimEkrani extends StatefulWidget {
  const TanitimEkrani({super.key});

  @override
  State<TanitimEkrani> createState() => _TanitimEkraniState();
}

class _TanitimEkraniState extends State<TanitimEkrani> {
  final PageController _sayfaKontrolcusu = PageController();
  int _gecerliSayfa = 0;

  final List<Map<String, String>> _tanitimVerileri = [
    {
      "baslik": "Fitness & Beslenme",
      "aciklama": "Gelişmiş yapay zeka desteğiyle hedeflerine giden yolda en profesyonel yardımcın.",
      "ikon": "⚡"
    },
    {
      "baslik": "Kişiselleştirilmiş Planlar",
      "aciklama": "Gemini AI ile vücut tipine, hedeflerine ve alerjilerine özel antrenman programları.",
      "ikon": "🏋️‍♂️"
    },
    {
      "baslik": "Dinamik Beslenme",
      "aciklama": "Kalori ve makro hedeflerine en uygun besin kombinasyonları anında parmaklarının ucunda.",
      "ikon": "🥗"
    },
    {
      "baslik": "Hadi Başlayalım!",
      "aciklama": "Gelişimini takip et, platoları tahmin et ve potansiyelini maksimuma çıkar.",
      "ikon": "🏆"
    },
  ];

  @override
  void dispose() {
    _sayfaKontrolcusu.dispose();
    super.dispose();
  }

  Future<void> _ileriyeTikla() async {
    HapticFeedback.lightImpact();
    if (_gecerliSayfa < _tanitimVerileri.length - 1) {
      _sayfaKontrolcusu.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('ilk_giris', false);

      if (mounted) {
        Navigator.push(
          context,
          SayfaGecisi.olustur(const KayitEkrani()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              UygulamaRenkleri.arkaPlanDegradeBasla,
              UygulamaRenkleri.arkaPlanDegradeBitir,
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Blurry ambient light circles for premium aesthetic
              Positioned(
                top: -50,
                right: -50,
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: UygulamaRenkleri.birincil.withValues(alpha: 0.15),
                  ),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
                    child: Container(color: Colors.transparent),
                  ),
                ),
              ),
              Positioned(
                bottom: 100,
                left: -80,
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: UygulamaRenkleri.ikincil.withValues(alpha: 0.12),
                  ),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
                    child: Container(color: Colors.transparent),
                  ),
                ),
              ),

              Column(
                children: [
                  const SizedBox(height: 24),
                  // Logo/App Title header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.flash_on, color: UygulamaRenkleri.birincil, size: 28),
                      const SizedBox(width: 8),
                      Text(
                        'ANTIGRAVITY FIT',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.0,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _sayfaKontrolcusu,
                      onPageChanged: (indeks) {
                        setState(() {
                          _gecerliSayfa = indeks;
                        });
                        HapticFeedback.selectionClick();
                      },
                      itemCount: _tanitimVerileri.length,
                      itemBuilder: (context, indeks) {
                        final veri = _tanitimVerileri[indeks];
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32),
                          child: Center(
                            child: GlassKart(
                              borderRadius: 32,
                              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    veri["ikon"]!,
                                    style: const TextStyle(fontSize: 72),
                                  ),
                                  const SizedBox(height: 32),
                                  Text(
                                    veri["baslik"]!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    veri["aciklama"]!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: UygulamaRenkleri.metinIkincil,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 40.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: List.generate(
                            _tanitimVerileri.length,
                            (indeks) => AnimatedContainer(
                              duration: const Duration(milliseconds: 350),
                              margin: const EdgeInsets.only(right: 8),
                              height: 8,
                              width: _gecerliSayfa == indeks ? 24 : 8,
                              decoration: BoxDecoration(
                                color: _gecerliSayfa == indeks
                                    ? UygulamaRenkleri.birincil
                                    : Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: _ileriyeTikla,
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [
                                  UygulamaRenkleri.birincil,
                                  UygulamaRenkleri.vurgu,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: UygulamaRenkleri.birincil.withValues(alpha: 0.35),
                                  blurRadius: 15,
                                  spreadRadius: 2,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.arrow_forward_ios,
                              color: Colors.black,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
