import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../../cekirdek/tema/glass_kart.dart';
import '../../../cekirdek/tema/sayfa_gecisleri.dart';
import '../../kimlik_dogrulama/saglayicilar/auth_servisi.dart';
import '../../fitness/ekranlar/fitness_ana_ekrani.dart';
import '../../beslenme/ekranlar/beslenme_ana_ekrani.dart';
import '../../gelisim_tahmini/ekranlar/gelisim_tahminleyici_ekrani.dart';
import '../../fitness/ekranlar/fitness_beslenme_ana_ekrani.dart';
import '../../antrenman/ekranlar/kronometre_ekrani.dart';

class AnaEkran extends StatelessWidget {
  const AnaEkran({super.key});

  String _getSelamlamaMetni() {
    final saat = DateTime.now().hour;
    if (saat >= 5 && saat < 12) return 'Günaydın ☀️';
    if (saat >= 12 && saat < 17) return 'İyi Günler 🌤️';
    if (saat >= 17 && saat < 22) return 'İyi Akşamlar 🌙';
    return 'İyi Geceler 🌌';
  }

  @override
  Widget build(BuildContext context) {
    final kullanici = FirebaseAuth.instance.currentUser;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: UygulamaRenkleri.birincil),
        actions: [
          IconButton(
            icon: const Icon(Icons.trending_up, color: UygulamaRenkleri.birincil),
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.push(
                context,
                SayfaGecisi.olustur(const GelisimTahminleyiciEkrani()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: Drawer(
        backgroundColor: UygulamaRenkleri.arkaPlan,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 1.2),
                    ),
                  ),
                  child: FutureBuilder<DocumentSnapshot>(
                    future: kullanici != null
                        ? FirebaseFirestore.instance
                              .collection('kullanicilar')
                              .doc(kullanici.uid)
                              .get()
                              .catchError((error) {
                                debugPrint('Kullanıcı verisi alınırken hata: $error');
                                throw error;
                              })
                        : null,
                    builder: (context, snapshot) {
                      String adSoyad = 'Kullanıcı';
                      String eposta = kullanici?.email ?? '';

                      if (snapshot.hasError) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            const CircleAvatar(
                              radius: 30,
                              backgroundColor: UygulamaRenkleri.birincil,
                              child: Icon(Icons.person_off, size: 36, color: Colors.black),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Erişim Hatası',
                              style: TextStyle(
                                color: UygulamaRenkleri.hata,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(eposta, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                          ],
                        );
                      }

                      if (snapshot.hasData && snapshot.data!.exists) {
                        final data = snapshot.data!.data() as Map<String, dynamic>;
                        adSoyad = '${data['ad']} ${data['soyad']}';
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: UygulamaRenkleri.birincil, width: 2),
                            ),
                            child: const CircleAvatar(
                              radius: 30,
                              backgroundColor: Colors.black54,
                              child: Icon(Icons.person, size: 36, color: UygulamaRenkleri.birincil),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            adSoyad,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(eposta, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                        ],
                      );
                    },
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.home_outlined, color: Colors.white70),
                  title: const Text('Ana Sayfa', style: TextStyle(color: Colors.white70)),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.trending_up_rounded, color: UygulamaRenkleri.birincil),
                  title: const Text('Gelişim Tahminleyicisi', style: TextStyle(color: Colors.white70)),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      SayfaGecisi.olustur(const GelisimTahminleyiciEkrani()),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.timer_outlined, color: UygulamaRenkleri.vurgu),
                  title: const Text('Kronometre & Sayaç', style: TextStyle(color: Colors.white70)),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      SayfaGecisi.olustur(const KronometreEkrani()),
                    );
                  },
                ),
                const Divider(color: Colors.white10),
                ListTile(
                  leading: const Icon(Icons.logout_rounded, color: UygulamaRenkleri.hata),
                  title: const Text('Çıkış Yap', style: TextStyle(color: UygulamaRenkleri.hata)),
                  onTap: () async {
                    HapticFeedback.mediumImpact();
                    final authServisi = Provider.of<AuthServisi>(context, listen: false);
                    await authServisi.cikisYap();
                  },
                ),
              ],
            ),
          ),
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    // Greeting and User Summary Card
                    FutureBuilder<DocumentSnapshot>(
                      future: kullanici != null
                          ? FirebaseFirestore.instance.collection('kullanicilar').doc(kullanici.uid).get()
                          : null,
                      builder: (context, snapshot) {
                        String ad = 'Sporcu';
                        if (snapshot.hasData && snapshot.data!.exists) {
                          final data = snapshot.data!.data() as Map<String, dynamic>;
                          ad = data['ad'] ?? 'Sporcu';
                        }
                        return GlassKart(
                          borderRadius: 24,
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getSelamlamaMetni(),
                                style: const TextStyle(
                                  color: UygulamaRenkleri.birincil,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Merhaba, $ad!',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Bugün hedeflerine bir adım daha yaklaşmaya hazır mısın? Aşağıdan programını seçerek hemen başla.',
                                style: TextStyle(
                                  color: UygulamaRenkleri.metinIkincil,
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    // Grid Menus
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: _menuKartiOlustur(
                              baglam: context,
                              baslik: 'Fitness',
                              aciklama: 'Egzersizler ve antrenmanlar',
                              ikon: Icons.fitness_center_rounded,
                              renk: UygulamaRenkleri.birincil,
                              tiklama: () {
                                Navigator.push(
                                  context,
                                  SayfaGecisi.olustur(const FitnessAnaEkrani()),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _menuKartiOlustur(
                              baglam: context,
                              baslik: 'Beslenme',
                              aciklama: 'Diyet ve makro takipleri',
                              ikon: Icons.restaurant_rounded,
                              renk: UygulamaRenkleri.vurgu,
                              tiklama: () {
                                Navigator.push(
                                  context,
                                  SayfaGecisi.olustur(const BeslenmeAnaEkrani()),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: _menuKartiOlustur(
                        baglam: context,
                        baslik: 'Fitness & Beslenme',
                        aciklama: 'Kombine yapay zeka destekli gelişim planın',
                        ikon: Icons.health_and_safety_rounded,
                        renk: UygulamaRenkleri.ikincil,
                        tamGenislik: true,
                        tiklama: () {
                          Navigator.push(
                            context,
                            SayfaGecisi.olustur(const FitnessBeslenmeAnaEkrani()),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuKartiOlustur({
    required BuildContext baglam,
    required String baslik,
    required String aciklama,
    required IconData ikon,
    required Color renk,
    required VoidCallback tiklama,
    bool tamGenislik = false,
  }) {
    return _InteractableMenuCard(
      baslik: baslik,
      aciklama: aciklama,
      ikon: ikon,
      renk: renk,
      tamGenislik: tamGenislik,
      onTap: () {
        HapticFeedback.lightImpact();
        tiklama();
      },
    );
  }
}

class _InteractableMenuCard extends StatefulWidget {
  final String baslik;
  final String aciklama;
  final IconData ikon;
  final Color renk;
  final bool tamGenislik;
  final VoidCallback onTap;

  const _InteractableMenuCard({
    required this.baslik,
    required this.aciklama,
    required this.ikon,
    required this.renk,
    required this.tamGenislik,
    required this.onTap,
  });

  @override
  State<_InteractableMenuCard> createState() => _InteractableMenuCardState();
}

class _InteractableMenuCardState extends State<_InteractableMenuCard> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.97),
      onTapUp: (_) => setState(() => _scale = 1.0),
      onTapCancel: () => setState(() => _scale = 1.0),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        child: GlassKart(
          borderRadius: 28,
          borderColor: widget.renk.withValues(alpha: 0.15),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          customShadow: BoxShadow(
            color: widget.renk.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(widget.tamGenislik ? 24 : 16),
                decoration: BoxDecoration(
                  color: widget.renk.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                  border: Border.all(color: widget.renk.withValues(alpha: 0.15), width: 1.5),
                ),
                child: Icon(
                  widget.ikon,
                  size: widget.tamGenislik ? 56 : 40,
                  color: widget.renk,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.baslik,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: widget.tamGenislik ? 22 : 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Text(
                  widget.aciklama,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: UygulamaRenkleri.metinIkincil,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
