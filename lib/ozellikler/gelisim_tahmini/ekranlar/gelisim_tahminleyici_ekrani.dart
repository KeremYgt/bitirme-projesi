import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../../cekirdek/tema/glass_kart.dart';
import '../servisler/linear_regression.dart';

class GelisimTahminleyiciEkrani extends StatefulWidget {
  const GelisimTahminleyiciEkrani({super.key});

  @override
  State<GelisimTahminleyiciEkrani> createState() => _GelisimTahminleyiciEkraniState();
}

class _GelisimTahminleyiciEkraniState extends State<GelisimTahminleyiciEkrani> {
  int _currentStep = 1; // 1: Gecmis Veriler, 2: Hedef Planlama, 3: Rapor

  double _baslangicKilo = 75.0;
  String _cinsiyet = 'Erkek';
  bool _profilYukleniyor = true;

  final List<TextEditingController> _kiloDenetleyiciler = List.generate(4, (_) => TextEditingController());
  final List<TextEditingController> _kaloriDenetleyiciler = List.generate(4, (_) => TextEditingController());
  final List<TextEditingController> _yagDenetleyiciler = List.generate(4, (_) => TextEditingController());
  final List<TextEditingController> _gucDenetleyiciler = List.generate(4, (_) => TextEditingController());

  final TextEditingController _hedefKaloriDenetleyici = TextEditingController(text: '2200');
  double _hedefAntrenmanSikligi = 4.0;

  Map<String, dynamic>? _analizSonuclari;
  String _seciliGrafikTuru = 'Kilo'; // Kilo, Yağ, Güç

  // Touch Chart Interaction
  int? _dokunulanIndex;
  Offset? _dokunmaPozisyonu;

  final _formKeyGecmis = GlobalKey<FormState>();
  final _formKeyHedef = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _profilVeVarsayilanlariYukle();
  }

  @override
  void dispose() {
    for (var c in _kiloDenetleyiciler) {
      c.dispose();
    }
    for (var c in _kaloriDenetleyiciler) {
      c.dispose();
    }
    for (var c in _yagDenetleyiciler) {
      c.dispose();
    }
    for (var c in _gucDenetleyiciler) {
      c.dispose();
    }
    _hedefKaloriDenetleyici.dispose();
    super.dispose();
  }

  Future<void> _profilVeVarsayilanlariYukle() async {
    try {
      final kullanici = FirebaseAuth.instance.currentUser;
      if (kullanici != null) {
        final doc = await FirebaseFirestore.instance
            .collection('kullanicilar')
            .doc(kullanici.uid)
            .get();

        if (doc.exists && mounted) {
          final data = doc.data() as Map<String, dynamic>;
          _baslangicKilo = (data['kilo'] ?? 75.0).toDouble();
          _cinsiyet = data['cinsiyet'] ?? 'Erkek';
        }
      }
    } catch (e) {
      debugPrint('Profil çekilirken hata oluştu: $e');
    } finally {
      _varsayilanVerileriDoldur();
      if (mounted) {
        setState(() {
          _profilYukleniyor = false;
        });
      }
    }
  }

  void _varsayilanVerileriDoldur() {
    _kiloDenetleyiciler[0].text = (_baslangicKilo - 0.9).toStringAsFixed(1);
    _kiloDenetleyiciler[1].text = (_baslangicKilo - 0.6).toStringAsFixed(1);
    _kiloDenetleyiciler[2].text = (_baslangicKilo - 0.3).toStringAsFixed(1);
    _kiloDenetleyiciler[3].text = _baslangicKilo.toStringAsFixed(1);

    _kaloriDenetleyiciler[0].text = '2000';
    _kaloriDenetleyiciler[1].text = '1950';
    _kaloriDenetleyiciler[2].text = '2050';
    _kaloriDenetleyiciler[3].text = '2000';

    double varsayilanYag = _cinsiyet == 'Erkek' ? 16.0 : 24.0;
    _yagDenetleyiciler[0].text = (varsayilanYag + 0.6).toStringAsFixed(1);
    _yagDenetleyiciler[1].text = (varsayilanYag + 0.4).toStringAsFixed(1);
    _yagDenetleyiciler[2].text = (varsayilanYag + 0.2).toStringAsFixed(1);
    _yagDenetleyiciler[3].text = varsayilanYag.toStringAsFixed(1);

    _gucDenetleyiciler[0].text = '60.0';
    _gucDenetleyiciler[1].text = '62.5';
    _gucDenetleyiciler[2].text = '62.5';
    _gucDenetleyiciler[3].text = '65.0';
  }

  void _tahminAnaliziniBaslat() {
    HapticFeedback.mediumImpact();
    if (_formKeyHedef.currentState == null || !_formKeyHedef.currentState!.validate()) {
      return;
    }

    try {
      List<double> kilolar = _kiloDenetleyiciler.map((c) => double.parse(c.text)).toList();
      List<double> kaloriler = _kaloriDenetleyiciler.map((c) => double.parse(c.text)).toList();
      List<double> yagOranlari = _yagDenetleyiciler.map((c) => double.parse(c.text)).toList();
      List<double> gucler = _gucDenetleyiciler.map((c) => double.parse(c.text)).toList();

      double hedefKalori = double.parse(_hedefKaloriDenetleyici.text);

      GelisimTahminMotoru motor = GelisimTahminMotoru(
        kilolar: kilolar,
        kaloriler: kaloriler,
        yagOranlari: yagOranlari,
        gucler: gucler,
        hedefKalori: hedefKalori,
        antrenmanSikligi: _hedefAntrenmanSikligi.toInt(),
      );

      setState(() {
        _analizSonuclari = motor.tahminEt();
        _currentStep = 3;
        _dokunulanIndex = null;
        _dokunmaPozisyonu = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lütfen tüm değerleri doğru formatta girin: $e'),
          backgroundColor: UygulamaRenkleri.hata,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  void _dokunmaGuncelle(Offset localPosition, double width) {
    double paddingLeft = 30.0;
    double paddingRight = 10.0;
    double chartWidth = width - paddingLeft - paddingRight;
    double touchX = localPosition.dx - paddingLeft;
    
    int index = (touchX / chartWidth * 7.0).round().clamp(0, 7);
    
    if (_dokunulanIndex != index) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _dokunmaPozisyonu = localPosition;
      _dokunulanIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Gelişim & Plato Tahminleyicisi'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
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
              _profilYukleniyor
                  ? const Center(child: CircularProgressIndicator(color: UygulamaRenkleri.birincil))
                  : Column(
                      children: [
                        _adimGostergesi(),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                            child: _currentStep == 1
                                ? _gecmisVeriFormu()
                                : _currentStep == 2
                                    ? _hedefPlanFormu()
                                    : _raporEkrani(),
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

  Widget _adimGostergesi() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      color: Colors.black.withValues(alpha: 0.15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _adimElemani(1, 'Geçmiş', _currentStep == 1),
          const Icon(Icons.arrow_forward_ios, size: 10, color: Colors.grey),
          _adimElemani(2, 'Hedef', _currentStep == 2),
          const Icon(Icons.arrow_forward_ios, size: 10, color: Colors.grey),
          _adimElemani(3, 'Rapor', _currentStep == 3),
        ],
      ),
    );
  }

  Widget _adimElemani(int index, String baslik, bool aktif) {
    Color renk = aktif ? UygulamaRenkleri.birincil : Colors.grey;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: aktif ? renk.withValues(alpha: 0.08) : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(color: renk, width: 1.5),
          ),
          child: Text(
            '$index',
            style: TextStyle(color: renk, fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          baslik,
          style: TextStyle(
            color: aktif ? Colors.white : Colors.grey,
            fontWeight: aktif ? FontWeight.bold : FontWeight.normal,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _gecmisVeriFormu() {
    return Form(
      key: _formKeyGecmis,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassKart(
            borderRadius: 20,
            padding: const EdgeInsets.all(16),
            borderColor: UygulamaRenkleri.birincil.withValues(alpha: 0.15),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: UygulamaRenkleri.birincil, size: 22),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Son 4 haftalık gelişim değerlerini giriniz. Değerler test amacıyla varsayılan doldurulmuştur.',
                    style: TextStyle(color: Colors.white, fontSize: 12, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(4, (index) {
            final haftaNo = index + 1;
            return GlassKart(
              borderRadius: 20,
              margin: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$haftaNo. Hafta Değerleri',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: UygulamaRenkleri.birincil,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _kiloDenetleyiciler[index],
                          keyboardType: TextInputType.number,
                          decoration: _inputDecor('Kilo (kg)', 'kg'),
                          validator: (v) => (v == null || v.isEmpty) ? 'Boş' : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _yagDenetleyiciler[index],
                          keyboardType: TextInputType.number,
                          decoration: _inputDecor('Yağ %', '%'),
                          validator: (v) => (v == null || v.isEmpty) ? 'Boş' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _kaloriDenetleyiciler[index],
                          keyboardType: TextInputType.number,
                          decoration: _inputDecor('Kalori', 'kcal'),
                          validator: (v) => (v == null || v.isEmpty) ? 'Boş' : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _gucDenetleyiciler[index],
                          keyboardType: TextInputType.number,
                          decoration: _inputDecor('Güç (Max)', 'kg'),
                          validator: (v) => (v == null || v.isEmpty) ? 'Boş' : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [UygulamaRenkleri.birincil, UygulamaRenkleri.vurgu],
              ),
            ),
            child: ElevatedButton(
              onPressed: () {
                HapticFeedback.lightImpact();
                if (_formKeyGecmis.currentState!.validate()) {
                  setState(() {
                    _currentStep = 2;
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text(
                'Hedef Planlamaya Geç',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hedefPlanFormu() {
    return Form(
      key: _formKeyHedef,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassKart(
            borderRadius: 24,
            borderColor: UygulamaRenkleri.ikincil.withValues(alpha: 0.15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: UygulamaRenkleri.ikincil, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'Gelecek Dönem Planınız',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Bu hedefler, lineer regresyon modelinin gelecek 4 haftalık gelişim hızını tahmin etmek için temel kalori katsayısını hesaplamakta kullanılacaktır.',
                  style: TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _hedefKaloriDenetleyici,
                  keyboardType: TextInputType.number,
                  decoration: _inputDecor('Hedeflenen Günlük Kalori Alımı', 'kcal', icon: Icons.restaurant_menu_rounded),
                  validator: (v) => (v == null || v.isEmpty) ? 'Gerekli' : null,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Haftalık Antrenman Sıklığı:',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${_hedefAntrenmanSikligi.toInt()} Gün',
                      style: const TextStyle(
                        color: UygulamaRenkleri.birincil,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Slider(
                  value: _hedefAntrenmanSikligi,
                  min: 1.0,
                  max: 7.0,
                  divisions: 6,
                  activeColor: UygulamaRenkleri.birincil,
                  inactiveColor: Colors.white.withValues(alpha: 0.08),
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _hedefAntrenmanSikligi = val;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      setState(() {
                        _currentStep = 1;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text('Geri', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      colors: [UygulamaRenkleri.birincil, UygulamaRenkleri.vurgu],
                    ),
                  ),
                  child: ElevatedButton(
                    onPressed: _tahminAnaliziniBaslat,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text(
                      'Tahmini Hesapla',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _raporEkrani() {
    if (_analizSonuclari == null) return const SizedBox.shrink();

    final List<TahminVerisi> tahminler = _analizSonuclari!['tahminler'];
    final bool plato = _analizSonuclari!['plato'];
    final List<String> oneriler = List<String>.from(_analizSonuclari!['oneriler']);

    List<double> gecmisVeriler = [];
    List<double> gelecekTahminler = tahminler.map((t) {
      if (_seciliGrafikTuru == 'Kilo') return t.kilo;
      if (_seciliGrafikTuru == 'Yağ') return t.yagOrani;
      return t.guc;
    }).toList();

    if (_seciliGrafikTuru == 'Kilo') {
      gecmisVeriler = _kiloDenetleyiciler.map((c) => double.parse(c.text)).toList();
    } else if (_seciliGrafikTuru == 'Yağ') {
      gecmisVeriler = _yagDenetleyiciler.map((c) => double.parse(c.text)).toList();
    } else {
      gecmisVeriler = _gucDenetleyiciler.map((c) => double.parse(c.text)).toList();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tab style choice chips
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: ['Kilo', 'Yağ', 'Güç'].map((tur) {
            final secili = _seciliGrafikTuru == tur;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(tur),
                selected: secili,
                selectedColor: UygulamaRenkleri.birincil,
                backgroundColor: Colors.white.withValues(alpha: 0.05),
                labelStyle: TextStyle(
                  color: secili ? Colors.black : Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onSelected: (val) {
                  HapticFeedback.lightImpact();
                  if (val) {
                    setState(() {
                      _seciliGrafikTuru = tur;
                      _dokunulanIndex = null;
                      _dokunmaPozisyonu = null;
                    });
                  }
                },
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // Interactive Bezier Chart Card
        GlassKart(
          borderRadius: 24,
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '8 Haftalık $_seciliGrafikTuru Grafiği',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                  ),
                  Row(
                    children: [
                      _grafikGosterge(UygulamaRenkleri.birincil, 'Geçmiş'),
                      const SizedBox(width: 10),
                      _grafikGosterge(UygulamaRenkleri.vurgu, 'Tahmin'),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Grafik üzerinde parmağınızı kaydırarak haftalık değerleri inceleyebilirsiniz.',
                style: TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 11),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Divider(color: Colors.white.withValues(alpha: 0.08), height: 16),
              ),
              SizedBox(
                height: 200,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return GestureDetector(
                      onPanStart: (details) => _dokunmaGuncelle(details.localPosition, constraints.maxWidth),
                      onPanUpdate: (details) => _dokunmaGuncelle(details.localPosition, constraints.maxWidth),
                      onPanEnd: (_) => setState(() { _dokunmaPozisyonu = null; _dokunulanIndex = null; }),
                      onTapDown: (details) => _dokunmaGuncelle(details.localPosition, constraints.maxWidth),
                      child: CustomPaint(
                        painter: CustomGelisimGrafigiRessami(
                          gecmisVeriler: gecmisVeriler,
                          gelecekTahminler: gelecekTahminler,
                          cizgiRengiGecmis: UygulamaRenkleri.birincil,
                          cizgiRengiGelecek: UygulamaRenkleri.vurgu,
                          dokunulanIndex: _dokunulanIndex,
                          dokunmaPozisyonu: _dokunmaPozisyonu,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        const Text(
          'Gelecek 4 Haftanın Tahmini Değerleri',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: tahminler.map((t) {
              return GlassKart(
                borderRadius: 20,
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Text(
                      '${t.hafta}. Hafta',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: UygulamaRenkleri.birincil,
                        fontSize: 13,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Container(width: 80, height: 1, color: Colors.white10),
                    ),
                    _raporSatir('Kilo', '${t.kilo} kg'),
                    const SizedBox(height: 6),
                    _raporSatir('Yağ', '%${t.yagOrani}'),
                    const SizedBox(height: 6),
                    _raporSatir('Güç', '${t.guc} kg'),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 20),

        // Plato / Recommendation box
        GlassKart(
          borderRadius: 24,
          borderColor: plato ? UygulamaRenkleri.hata : UygulamaRenkleri.glassKenarlik,
          backgroundGradients: plato
              ? [
                  UygulamaRenkleri.hata.withValues(alpha: 0.08),
                  UygulamaRenkleri.hata.withValues(alpha: 0.01),
                ]
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    plato ? Icons.warning_amber_rounded : Icons.auto_awesome,
                    color: plato ? UygulamaRenkleri.hata : UygulamaRenkleri.birincil,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    plato ? 'Plato (Durgunluk) Durumu' : 'Yapay Zeka Önerileri',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: plato ? UygulamaRenkleri.hata : Colors.white,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Divider(color: Colors.white.withValues(alpha: 0.08), height: 16),
              ),
              ...oneriler.map((o) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('⚡ ', style: TextStyle(color: UygulamaRenkleri.birincil, fontSize: 13)),
                      Expanded(
                        child: Text(
                          o,
                          style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 28),

        Container(
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [UygulamaRenkleri.birincil, UygulamaRenkleri.vurgu],
            ),
          ),
          child: ElevatedButton.icon(
            onPressed: () {
              HapticFeedback.mediumImpact();
              setState(() {
                _currentStep = 1;
              });
            },
            icon: const Icon(Icons.refresh_rounded, color: Colors.black),
            label: const Text('Yeni Hesaplama Yap', style: TextStyle(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _grafikGosterge(Color renk, String etiket) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 4,
          decoration: BoxDecoration(color: renk, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 6),
        Text(etiket, style: const TextStyle(color: Colors.grey, fontSize: 11)),
      ],
    );
  }

  Widget _raporSatir(String etiket, String deger) {
    return Column(
      children: [
        Text(etiket, style: const TextStyle(color: Colors.grey, fontSize: 10)),
        const SizedBox(height: 2),
        Text(deger, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 12)),
      ],
    );
  }

  InputDecoration _inputDecor(String label, String suffix, {IconData? icon}) {
    return InputDecoration(
      labelText: label,
      suffixText: suffix,
      prefixIcon: icon != null ? Icon(icon, color: UygulamaRenkleri.birincil, size: 20) : null,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: UygulamaRenkleri.birincil, width: 1.5),
      ),
      filled: true,
      fillColor: Colors.black.withValues(alpha: 0.2),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }
}

class CustomGelisimGrafigiRessami extends CustomPainter {
  final List<double> gecmisVeriler;
  final List<double> gelecekTahminler;
  final Color cizgiRengiGecmis;
  final Color cizgiRengiGelecek;
  final int? dokunulanIndex;
  final Offset? dokunmaPozisyonu;

  CustomGelisimGrafigiRessami({
    required this.gecmisVeriler,
    required this.gelecekTahminler,
    required this.cizgiRengiGecmis,
    required this.cizgiRengiGelecek,
    this.dokunulanIndex,
    this.dokunmaPozisyonu,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (gecmisVeriler.length != 4 || gelecekTahminler.length != 4) return;

    List<double> tumVeriler = [...gecmisVeriler, ...gelecekTahminler];

    double minVal = tumVeriler.reduce(min);
    double maxVal = tumVeriler.reduce(max);
    double valRange = maxVal - minVal;
    if (valRange == 0) valRange = 1.0;

    minVal -= valRange * 0.1;
    maxVal += valRange * 0.1;
    valRange = maxVal - minVal;

    double paddingLeft = 30.0;
    double paddingRight = 10.0;
    double paddingTop = 15.0;
    double paddingBottom = 20.0;

    double chartWidth = size.width - paddingLeft - paddingRight;
    double chartHeight = size.height - paddingTop - paddingBottom;

    // Grid lines
    Paint gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..strokeWidth = 1.0;

    int gridCount = 4;
    for (int i = 0; i <= gridCount; i++) {
      double y = paddingTop + chartHeight * (i / gridCount);
      _drawDashedLine(canvas, Offset(paddingLeft, y), Offset(size.width - paddingRight, y), gridPaint, 4.0, 4.0);
      
      double val = maxVal - (valRange * (i / gridCount));
      TextPainter(
        text: TextSpan(
          text: val.toStringAsFixed(1),
          style: const TextStyle(color: Colors.grey, fontSize: 8),
        ),
        textDirection: TextDirection.ltr,
      )
        ..layout()
        ..paint(canvas, Offset(2, y - 6));
    }

    double getX(int index) {
      return paddingLeft + chartWidth * (index / 7.0);
    }

    double getY(double val) {
      return paddingTop + chartHeight * (1.0 - ((val - minVal) / valRange));
    }

    // Draw vertical dotted gridlines for each week
    for (int i = 0; i < 8; i++) {
      double x = getX(i);
      _drawDashedLine(canvas, Offset(x, paddingTop), Offset(x, size.height - paddingBottom), gridPaint, 4.0, 4.0);
    }

    // Build curve path
    Path gecmisPath = Path();
    gecmisPath.moveTo(getX(0), getY(gecmisVeriler[0]));
    for (int i = 0; i < 3; i++) {
      double x1 = getX(i);
      double y1 = getY(gecmisVeriler[i]);
      double x2 = getX(i + 1);
      double y2 = getY(gecmisVeriler[i + 1]);
      gecmisPath.cubicTo((x1 + x2) / 2, y1, (x1 + x2) / 2, y2, x2, y2);
    }

    Path gelecekPath = Path();
    gelecekPath.moveTo(getX(3), getY(gecmisVeriler[3]));
    for (int i = 0; i < 4; i++) {
      double x1 = getX(3 + i);
      double y1 = i == 0 ? getY(gecmisVeriler[3]) : getY(gelecekTahminler[i - 1]);
      double x2 = getX(4 + i);
      double y2 = getY(gelecekTahminler[i]);
      gelecekPath.cubicTo((x1 + x2) / 2, y1, (x1 + x2) / 2, y2, x2, y2);
    }

    // Draw Gradient Fill under the curve
    Path fillPath = Path();
    fillPath.moveTo(getX(0), getY(gecmisVeriler[0]));
    for (int i = 0; i < 3; i++) {
      double x1 = getX(i);
      double y1 = getY(gecmisVeriler[i]);
      double x2 = getX(i + 1);
      double y2 = getY(gecmisVeriler[i + 1]);
      fillPath.cubicTo((x1 + x2) / 2, y1, (x1 + x2) / 2, y2, x2, y2);
    }
    for (int i = 0; i < 4; i++) {
      double x1 = getX(3 + i);
      double y1 = i == 0 ? getY(gecmisVeriler[3]) : getY(gelecekTahminler[i - 1]);
      double x2 = getX(4 + i);
      double y2 = getY(gelecekTahminler[i]);
      fillPath.cubicTo((x1 + x2) / 2, y1, (x1 + x2) / 2, y2, x2, y2);
    }
    fillPath.lineTo(getX(7), size.height - paddingBottom);
    fillPath.lineTo(getX(0), size.height - paddingBottom);
    fillPath.close();

    Paint fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          cizgiRengiGecmis.withValues(alpha: 0.12),
          cizgiRengiGelecek.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTRB(paddingLeft, paddingTop, size.width - paddingRight, size.height - paddingBottom))
      ..style = PaintingStyle.fill;
    canvas.drawPath(fillPath, fillPaint);

    // Draw Neon Glowing Lines
    // Glow shadows
    Paint gecmisShadow = Paint()
      ..color = cizgiRengiGecmis.withValues(alpha: 0.12)
      ..strokeWidth = 9.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(gecmisPath, gecmisShadow);

    Paint gelecekShadow = Paint()
      ..color = cizgiRengiGelecek.withValues(alpha: 0.12)
      ..strokeWidth = 9.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(gelecekPath, gelecekShadow);

    // Solid main lines
    Paint gecmisLine = Paint()
      ..color = cizgiRengiGecmis
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(gecmisPath, gecmisLine);

    Paint gelecekLine = Paint()
      ..color = cizgiRengiGelecek
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(gelecekPath, gelecekLine);

    // Draw normal points
    Paint noktaPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 8; i++) {
      double x = getX(i);
      double y = getY(tumVeriler[i]);
      bool isGecmis = i < 4;

      noktaPaint.color = isGecmis ? cizgiRengiGecmis : cizgiRengiGelecek;
      canvas.drawCircle(Offset(x, y), 4.5, noktaPaint);
      canvas.drawCircle(Offset(x, y), 2.0, Paint()..color = Colors.black);

      // Normal labels (only show if not active touch or if not this index)
      if (dokunulanIndex == null || dokunulanIndex != i) {
        TextPainter(
          text: TextSpan(
            text: tumVeriler[i].toStringAsFixed(1),
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 8.5,
              fontWeight: FontWeight.normal,
            ),
          ),
          textDirection: TextDirection.ltr,
        )
          ..layout()
          ..paint(canvas, Offset(x - 9, y - 16));
      }

      if (i == 0 || i == 3 || i == 7) {
        TextPainter(
          text: TextSpan(
            text: '${i + 1}. Hft',
            style: const TextStyle(color: Colors.grey, fontSize: 9, fontWeight: FontWeight.bold),
          ),
          textDirection: TextDirection.ltr,
        )
          ..layout()
          ..paint(canvas, Offset(x - 12, size.height - paddingBottom + 4));
      }
    }

    // Draw touch cursor guide line & floating tooltip
    if (dokunulanIndex != null) {
      double activeX = getX(dokunulanIndex!);
      double activeY = getY(tumVeriler[dokunulanIndex!]);
      Color activeColor = dokunulanIndex! < 4 ? cizgiRengiGecmis : cizgiRengiGelecek;

      // Vertical guide line
      Paint activeGuidePaint = Paint()
        ..color = activeColor.withValues(alpha: 0.3)
        ..strokeWidth = 1.2;
      _drawDashedLine(canvas, Offset(activeX, paddingTop), Offset(activeX, size.height - paddingBottom), activeGuidePaint, 4.0, 3.0);

      // Glowing circle highlight
      Paint outerGlow = Paint()
        ..color = activeColor.withValues(alpha: 0.25)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(activeX, activeY), 12.0, outerGlow);

      Paint innerGlow = Paint()
        ..color = activeColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(activeX, activeY), 6.5, innerGlow);
      canvas.drawCircle(Offset(activeX, activeY), 2.5, Paint()..color = Colors.black);

      // Floating tooltip box
      String label = '${dokunulanIndex! + 1}. Hafta: ${tumVeriler[dokunulanIndex!].toStringAsFixed(1)}';
      TextPainter tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      double tpW = tp.width + 16;
      double tpH = tp.height + 8;
      double tpX = (activeX - tpW / 2).clamp(paddingLeft, size.width - paddingRight - tpW);
      double tpY = activeY - tpH - 12;

      Paint tooltipBg = Paint()
        ..color = Colors.black.withValues(alpha: 0.85)
        ..style = PaintingStyle.fill;
      Paint tooltipBorder = Paint()
        ..color = activeColor.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;

      RRect toolTipRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(tpX, tpY, tpW, tpH),
        const Radius.circular(8),
      );
      canvas.drawRRect(toolTipRect, tooltipBg);
      canvas.drawRRect(toolTipRect, tooltipBorder);

      tp.paint(canvas, Offset(tpX + 8, tpY + 4));
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint, double dashWidth, double dashSpace) {
    double distance = (p2 - p1).distance;
    double cur = 0;
    Offset direction = (p2 - p1) / distance;
    while (cur < distance) {
      canvas.drawLine(
        p1 + direction * cur,
        p1 + direction * (cur + dashWidth > distance ? distance : cur + dashWidth),
        paint,
      );
      cur += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomGelisimGrafigiRessami oldDelegate) {
    return oldDelegate.gecmisVeriler != gecmisVeriler ||
        oldDelegate.gelecekTahminler != gelecekTahminler ||
        oldDelegate.cizgiRengiGecmis != cizgiRengiGecmis ||
        oldDelegate.cizgiRengiGelecek != cizgiRengiGelecek ||
        oldDelegate.dokunulanIndex != dokunulanIndex ||
        oldDelegate.dokunmaPozisyonu != dokunmaPozisyonu;
  }
}
