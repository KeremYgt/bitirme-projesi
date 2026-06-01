import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../../cekirdek/tema/glass_kart.dart';
import '../../../cekirdek/tema/sayfa_gecisleri.dart';
import 'fitness_program_olusturma_ekrani.dart';

class FitnessSecimEkrani extends StatefulWidget {
  final String tur; // 'Fitness', 'Beslenme', 'Fitness & Beslenme'
  
  const FitnessSecimEkrani({super.key, required this.tur});

  @override
  State<FitnessSecimEkrani> createState() => _FitnessSecimEkraniState();
}

class _FitnessSecimEkraniState extends State<FitnessSecimEkrani> {
  String? _secilenHedef;
  String? _secilenAltHedef;
  int _antrenmanGunleri = 3;

  final Map<String, String> _hedefBilgileri = {
    'Bulk': 'Kas kütlesini artırmak için kalori fazlası alınan dönem.',
    'Definasyon': 'Yağ yakmak ve kasları belirginleştirmek için kalori açığı oluşturulan dönem.',
    'Maintenance': 'Mevcut kiloyu ve kas kütlesini korumak için günlük harcanan kadar kalori alınan dönem.',
  };

  void _bilgiDiyaloguGoster(String baslik, String icerik) {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: UygulamaRenkleri.yuzey,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(baslik, style: const TextStyle(color: UygulamaRenkleri.birincil, fontWeight: FontWeight.bold)),
        content: Text(icerik, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Anladım', style: TextStyle(color: UygulamaRenkleri.birincil, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _hesaplaVeIlerle() {
    HapticFeedback.mediumImpact();
    Navigator.push(
      context,
      SayfaGecisi.olustur(FitnessProgramOlusturmaEkrani(
        isCombined: widget.tur == 'Fitness & Beslenme',
        hedef: _secilenAltHedef ?? _secilenHedef!,
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text('${widget.tur} Hedefi'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Container(
        height: double.infinity,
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
              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Hedefini Belirle',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Programını hedeflerine en uygun şekilde optimize edebilmemiz için bir seçim yap.',
                      style: TextStyle(fontSize: 14, color: UygulamaRenkleri.metinIkincil),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 28),
                    ..._hedefBilgileri.keys.map((hedef) => _secimKartiOlustur(
                      baslik: hedef,
                      secildiMi: _secilenHedef == hedef,
                      bilgi: _hedefBilgileri[hedef]!,
                      tiklama: () {
                        HapticFeedback.lightImpact();
                        setState(() {
                          _secilenHedef = hedef;
                          _secilenAltHedef = null;
                        });
                      },
                    )),
                    if (_secilenHedef == 'Bulk') ...[
                      const SizedBox(height: 24),
                      const Text(
                        'Bulk Türünü Seç',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _altSecimKartiOlustur('Clean Bulk', 'Sağlıklı besinlerle kalori artışı.'),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _altSecimKartiOlustur('Dirty Bulk', 'Hızlı kilo alımı için serbest beslenme.'),
                          ),
                        ],
                      ),
                    ],
                    if (_secilenHedef != null && (_secilenHedef != 'Bulk' || _secilenAltHedef != null)) ...[
                      const SizedBox(height: 32),
                      const Text(
                        'Haftalık Antrenman Sıklığı',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      GlassKart(
                        borderRadius: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                        child: Column(
                          children: [
                            Text(
                              '$_antrenmanGunleri Gün Antrenman / ${7 - _antrenmanGunleri} Gün Dinlenme',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                            const SizedBox(height: 12),
                            Slider(
                              value: _antrenmanGunleri.toDouble(),
                              min: 1,
                              max: 7,
                              divisions: 6,
                              activeColor: UygulamaRenkleri.birincil,
                              inactiveColor: Colors.white.withValues(alpha: 0.08),
                              onChanged: (deger) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _antrenmanGunleri = deger.toInt();
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: const LinearGradient(
                            colors: [UygulamaRenkleri.birincil, UygulamaRenkleri.vurgu],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: UygulamaRenkleri.birincil.withValues(alpha: 0.2),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _hesaplaVeIlerle,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'Programı Oluştur',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ]
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _secimKartiOlustur({
    required String baslik,
    required bool secildiMi,
    required String bilgi,
    required VoidCallback tiklama,
  }) {
    return GestureDetector(
      onTap: tiklama,
      child: GlassKart(
        borderRadius: 20,
        margin: const EdgeInsets.only(bottom: 14),
        borderColor: secildiMi ? UygulamaRenkleri.birincil : UygulamaRenkleri.glassKenarlik,
        backgroundGradients: secildiMi
            ? [
                UygulamaRenkleri.birincil.withValues(alpha: 0.08),
                UygulamaRenkleri.birincil.withValues(alpha: 0.02),
              ]
            : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              baslik,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: secildiMi ? UygulamaRenkleri.birincil : Colors.white,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.info_outline_rounded, size: 20),
              color: secildiMi ? UygulamaRenkleri.birincil : UygulamaRenkleri.metinIkincil,
              onPressed: () => _bilgiDiyaloguGoster(baslik, bilgi),
            ),
          ],
        ),
      ),
    );
  }

  Widget _altSecimKartiOlustur(String baslik, String bilgi) {
    final secildiMi = _secilenAltHedef == baslik;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() {
          _secilenAltHedef = baslik;
        });
      },
      child: GlassKart(
        borderRadius: 20,
        borderColor: secildiMi ? UygulamaRenkleri.vurgu : UygulamaRenkleri.glassKenarlik,
        backgroundGradients: secildiMi
            ? [
                UygulamaRenkleri.vurgu.withValues(alpha: 0.08),
                UygulamaRenkleri.vurgu.withValues(alpha: 0.02),
              ]
            : null,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              baslik,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: secildiMi ? UygulamaRenkleri.vurgu : Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            IconButton(
              icon: const Icon(Icons.info_outline_rounded, size: 18),
              color: secildiMi ? UygulamaRenkleri.vurgu : UygulamaRenkleri.metinIkincil,
              onPressed: () => _bilgiDiyaloguGoster(baslik, bilgi),
            ),
          ],
        ),
      ),
    );
  }
}
