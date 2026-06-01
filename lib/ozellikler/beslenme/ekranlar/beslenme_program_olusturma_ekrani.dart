import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../../cekirdek/tema/glass_kart.dart';
import '../../../cekirdek/tema/animasyonlu_liste_elemani.dart';
import '../../../modeller/besin_modeli.dart';
import '../../../cekirdek/servisler/gemini_servisi.dart';

class BeslenmeProgramOlusturmaEkrani extends StatefulWidget {
  final bool isCombined;
  final String? fitnessProgramId;
  final String? fitnessHedef;

  const BeslenmeProgramOlusturmaEkrani({
    super.key,
    required this.isCombined,
    this.fitnessProgramId,
    this.fitnessHedef,
  });

  @override
  State<BeslenmeProgramOlusturmaEkrani> createState() => _BeslenmeProgramOlusturmaEkraniState();
}

class _BeslenmeProgramOlusturmaEkraniState extends State<BeslenmeProgramOlusturmaEkrani> {
  int _currentStep = 1; // 1: Hedef Secimi, 2: Alerji Secimi, 3: Yapay Zeka Hesaplama, 4: Günlük Besin Secimi
  String? _secilenHedef;

  // AI Hesaplama Sonuçları
  double _bmr = 0.0;
  double _tdee = 0.0;
  double _hedefKalori = 0.0;
  double _hedefProtein = 0.0;
  double _hedefKarbonhidrat = 0.0;
  double _hedefYag = 0.0;

  // Alerji Bilgileri
  final Set<String> _alerjikBesinIdleri = {};
  final TextEditingController _alerjiAramaDenetleyici = TextEditingController();
  List<Besin> _filtrelenmisAlerjiBesinler = [];

  // Günlük Plan Yapısı
  final int _toplamGunSayisi = 7;
  int _currentWorkingDay = 1;
  final Map<int, List<Map<String, dynamic>>> _gunlukBesinler = {};
  
  // Besin Arama ve Listeleme
  List<Besin> _tumBesinler = [];
  List<Besin> _filtrelenmisBesinler = [];
  bool _besinlerYukleniyor = true;
  String _seciliKategori = 'Tümü';
  final TextEditingController _aramaDenetleyici = TextEditingController();

  // Seçilen gün içindeki besin gramajları: {besinId: gramaj}
  final Map<String, double> _currentDayBesinGramlar = {};
  final Set<String> _currentDaySecilenIdler = {};

  final List<String> _kategoriler = [
    'Tümü',
    'Et ve Kümes Hayvanları',
    'Balık ve Deniz Ürünleri',
    'Yumurta ve Süt Ürünleri',
    'Tahıllar ve Baklagiller',
    'Sebzeler',
    'Meyveler',
    'Kuruyemişler ve Tohumlar',
    'Yağlar ve Soslar',
  ];

  @override
  void initState() {
    super.initState();
    _besinleriYukle();
    _aramaDenetleyici.addListener(_aramaYap);
    _alerjiAramaDenetleyici.addListener(_alerjiAramaYap);
  }

  @override
  void dispose() {
    _aramaDenetleyici.dispose();
    _alerjiAramaDenetleyici.dispose();
    super.dispose();
  }

  Future<void> _besinleriYukle() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('besinler').get();
      final list = snapshot.docs.map((doc) => Besin.fromFirestore(doc)).toList();
      list.sort((a, b) => a.isim.toLowerCase().compareTo(b.isim.toLowerCase()));

      setState(() {
        _tumBesinler = list;
        _filtrelenmisBesinler = List.from(list);
        _filtrelenmisAlerjiBesinler = List.from(list);
        _besinlerYukleniyor = false;
      });
    } catch (e) {
      debugPrint('Besin yüklenirken hata: $e');
    }
  }

  void _aramaYap() {
    final arama = _aramaDenetleyici.text.toLowerCase();
    setState(() {
      _filtrelenmisBesinler = _tumBesinler.where((b) {
        final isimUyar = b.isim.toLowerCase().contains(arama);
        final kategoriUyar = _seciliKategori == 'Tümü' || b.kategori == _seciliKategori;
        return isimUyar && kategoriUyar;
      }).toList();
    });
  }

  void _alerjiAramaYap() {
    final arama = _alerjiAramaDenetleyici.text.toLowerCase();
    setState(() {
      _filtrelenmisAlerjiBesinler = _tumBesinler.where((b) {
        return b.isim.toLowerCase().contains(arama);
      }).toList();
    });
  }

  Future<void> _yapayZekaHesapla() async {
    HapticFeedback.mediumImpact();
    setState(() {
      _currentStep = 3;
    });

    try {
      final kullanici = FirebaseAuth.instance.currentUser;
      if (kullanici == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(kullanici.uid)
          .get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final double kilo = (data['kilo'] ?? 70.0).toDouble();
        final double boy = (data['boy'] ?? 175.0).toDouble();
        final int yas = data['yas'] ?? 25;
        final String cinsiyet = data['cinsiyet'] ?? 'Erkek';
        final String hareket = data['hareketSeviyesi'] ?? 'Orta Düzey (Düzenli Antrenman)';

        if (cinsiyet == 'Erkek') {
          _bmr = 10 * kilo + 6.25 * boy - 5 * yas + 5;
        } else if (cinsiyet == 'Kadın') {
          _bmr = 10 * kilo + 6.25 * boy - 5 * yas - 161;
        } else {
          _bmr = 10 * kilo + 6.25 * boy - 5 * yas - 80;
        }

        double multiplier = 1.375;
        if (hareket.contains('Hareketsiz')) multiplier = 1.2;
        if (hareket.contains('Az Hareketli')) multiplier = 1.375;
        if (hareket.contains('Orta Düzey')) multiplier = 1.55;
        if (hareket.contains('Çok Hareketli')) multiplier = 1.725;

        _tdee = _bmr * multiplier;

        if (_secilenHedef == 'Kas kütlesi kazanma') {
          _hedefKalori = _tdee + 400;
        } else if (_secilenHedef == 'Yağ yakma') {
          _hedefKalori = _tdee - 500;
        } else if (_secilenHedef == 'Yağ yakarken kas kazanma') {
          _hedefKalori = _tdee - 200;
        } else {
          _hedefKalori = _tdee;
        }

        _hedefProtein = kilo * 2.0;
        _hedefYag = (_hedefKalori * 0.25) / 9;

        final proteinKcal = _hedefProtein * 4;
        final yagKcal = _hedefYag * 9;
        _hedefKarbonhidrat = (_hedefKalori - proteinKcal - yagKcal) / 4;

        setState(() {});
      }
    } catch (e) {
      debugPrint('AI hesaplama hatası: $e');
    }
  }

  void _devamEtBesinSecimi() {
    HapticFeedback.mediumImpact();
    setState(() {
      _currentStep = 4;
      _currentWorkingDay = 1;
      _currentDaySecilenIdler.clear();
      _currentDayBesinGramlar.clear();
    });
  }

  void _gramajDiyaloguGoster(Besin besin) {
    HapticFeedback.lightImpact();
    final controller = TextEditingController(
      text: (_currentDayBesinGramlar[besin.id] ?? 100.0).toInt().toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: UygulamaRenkleri.yuzey,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          '${besin.isim} Gramajı',
          style: const TextStyle(color: UygulamaRenkleri.vurgu, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Miktar (Gram)',
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: UygulamaRenkleri.vurgu)),
          ),
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kapat', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              final double? g = double.tryParse(controller.text);
              if (g != null && g > 0) {
                setState(() {
                  _currentDayBesinGramlar[besin.id] = g;
                  _currentDaySecilenIdler.add(besin.id);
                });
                Navigator.pop(context);
              }
            },
            child: const Text('Kaydet', style: TextStyle(color: UygulamaRenkleri.vurgu, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _gunlukKaydet() {
    HapticFeedback.mediumImpact();
    if (_currentDaySecilenIdler.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Lütfen bugün için en az 1 besin ekleyin.'),
          backgroundColor: UygulamaRenkleri.hata,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    final List<Map<String, dynamic>> gununBesinleri = [];
    for (var id in _currentDaySecilenIdler) {
      final besin = _tumBesinler.firstWhere((b) => b.id == id);
      final gram = _currentDayBesinGramlar[id] ?? 100.0;
      final degerler = besin.degerleriHesapla(gram);

      gununBesinleri.add({
        'id': besin.id,
        'isim': besin.isim,
        'miktar': gram,
        'kalori': degerler['kalori'],
        'protein': degerler['protein'],
        'karbonhidrat': degerler['karbonhidrat'],
        'yag': degerler['yag'],
      });
    }

    _gunlukBesinler[_currentWorkingDay] = gununBesinleri;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$_currentWorkingDay. Gün beslenmesi kaydedildi.'),
        backgroundColor: UygulamaRenkleri.basari,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 1),
      ),
    );

    if (_currentWorkingDay < _toplamGunSayisi) {
      setState(() {
        _currentWorkingDay++;
        _currentDaySecilenIdler.clear();
        _currentDayBesinGramlar.clear();
      });
    } else {
      _programiTamamla();
    }
  }

  Future<void> _programiTamamla() async {
    final kullanici = FirebaseAuth.instance.currentUser;
    if (kullanici == null) return;

    if (widget.isCombined) {
      final textController = TextEditingController(text: 'Benim Fitness & Beslenme Programım');
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: UygulamaRenkleri.yuzey,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text(
            'Programınıza İsim Verin',
            style: TextStyle(color: UygulamaRenkleri.birincil, fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: textController,
            decoration: InputDecoration(
              hintText: 'Program Adı',
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: UygulamaRenkleri.birincil),
              ),
            ),
            style: const TextStyle(color: Colors.white),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('İptal', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () async {
                final isim = textController.text.trim();
                if (isim.isEmpty) return;
                
                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);
                
                navigator.pop();

                if (widget.fitnessProgramId != null) {
                  await FirebaseFirestore.instance
                      .collection('programlar')
                      .doc(widget.fitnessProgramId)
                      .update({
                        'isim': '$isim - Fitness',
                        'isCombined': true,
                      });
                }

                await _saveToFirestore(kullanici.uid, '$isim - Beslenme');

                messenger.showSnackBar(
                  SnackBar(
                    content: const Text('Fitness ve Beslenme programınız başarıyla kaydedildi!'),
                    backgroundColor: UygulamaRenkleri.basari,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                );
                navigator.popUntil((route) => route.isFirst);
              },
              child: const Text('Kaydet', style: TextStyle(color: UygulamaRenkleri.birincil, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } else {
      final textController = TextEditingController(text: 'Benim Beslenme Programım');
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: UygulamaRenkleri.yuzey,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text(
            'Programa İsim Verin',
            style: TextStyle(color: UygulamaRenkleri.vurgu, fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: textController,
            decoration: InputDecoration(
              hintText: 'Program Adı',
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: UygulamaRenkleri.vurgu),
              ),
            ),
            style: const TextStyle(color: Colors.white),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('İptal', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () async {
                final isim = textController.text.trim();
                if (isim.isEmpty) return;

                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);

                navigator.pop();

                await _saveToFirestore(kullanici.uid, isim);
                
                messenger.showSnackBar(
                  SnackBar(
                    content: const Text('Beslenme programı başarıyla kaydedildi!'),
                    backgroundColor: UygulamaRenkleri.basari,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                );
                navigator.pop(true);
              },
              child: const Text('Kaydet', style: TextStyle(color: UygulamaRenkleri.vurgu, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _saveToFirestore(String uid, String programIsmi) async {
    final Map<String, dynamic> gunlerMap = {};
    _gunlukBesinler.forEach((gunNo, besinler) {
      gunlerMap[gunNo.toString()] = {
        'besinler': besinler,
      };
    });

    await FirebaseFirestore.instance.collection('programlar').add({
      'kullaniciId': uid,
      'isim': programIsmi,
      'tip': 'beslenme',
      'hedef': _secilenHedef,
      'hedefKalori': _hedefKalori,
      'hedefProtein': _hedefProtein,
      'hedefKarbonhidrat': _hedefKarbonhidrat,
      'hedefYag': _hedefYag,
      'gunler': gunlerMap,
      'isCombined': widget.isCombined,
      'olusturmaTarihi': FieldValue.serverTimestamp(),
    });
  }

  Future<Map<String, dynamic>> _userProfileGetir() async {
    final kullanici = FirebaseAuth.instance.currentUser;
    if (kullanici == null) return {};
    final doc = await FirebaseFirestore.instance.collection('kullanicilar').doc(kullanici.uid).get();
    if (doc.exists) {
      return doc.data() as Map<String, dynamic>;
    }
    return {};
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Beslenme Programı Ekle'),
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
              _besinlerYukleniyor
                  ? const Center(child: CircularProgressIndicator(color: UygulamaRenkleri.vurgu))
                  : _currentStep == 1
                      ? _hedefSecimArayuzu()
                      : _currentStep == 2
                          ? _alerjiSecimArayuzu()
                          : _currentStep == 3
                              ? _yapayZekaHesaplamaArayuzu()
                              : _besinSecimArayuzu(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hedefSecimArayuzu() {
    final hedefler = [
      'Kas kütlesi kazanma',
      'Yağ yakma',
      'Yağ yakarken kas kazanma',
      'Kilo koruma',
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Beslenme Hedefini Seç',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          const Text(
            'Hedefine göre günlük makro ve kalori değerlerini yapay zeka ile hesaplayacağız.',
            style: TextStyle(fontSize: 14, color: UygulamaRenkleri.metinIkincil),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ...hedefler.map((h) {
            final secildi = _secilenHedef == h;
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              height: 56,
              child: GlassKart(
                borderRadius: 16,
                padding: EdgeInsets.zero,
                borderColor: secildi ? UygulamaRenkleri.vurgu : UygulamaRenkleri.glassKenarlik,
                backgroundGradients: secildi
                    ? [
                        UygulamaRenkleri.vurgu.withValues(alpha: 0.08),
                        UygulamaRenkleri.vurgu.withValues(alpha: 0.02),
                      ]
                    : null,
                child: ElevatedButton(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    setState(() {
                      _secilenHedef = h;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: secildi ? UygulamaRenkleri.vurgu : Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(h, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                ),
              ),
            );
          }),
          const SizedBox(height: 24),
          if (_secilenHedef != null)
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [UygulamaRenkleri.vurgu, UygulamaRenkleri.birincil],
                ),
                boxShadow: [
                  BoxShadow(
                    color: UygulamaRenkleri.vurgu.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  setState(() {
                    _currentStep = 2;
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('Devam Et', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _alerjiSecimArayuzu() {
    return Column(
      children: [
        const SizedBox(height: 16),
        const Text(
          'Alerjin Olan Besinleri Seç',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.0),
          child: Text(
            'Seçtiğin besinler otomatik plan doldurmada yer almayacaktır. Alerjin yoksa doğrudan geçebilirsin.',
            style: TextStyle(fontSize: 13, color: UygulamaRenkleri.metinIkincil),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: TextField(
            controller: _alerjiAramaDenetleyici,
            decoration: InputDecoration(
              hintText: 'Alerjen besin ara...',
              prefixIcon: const Icon(Icons.search, color: UygulamaRenkleri.metinIkincil),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: UygulamaRenkleri.vurgu, width: 1.5),
              ),
              filled: true,
              fillColor: Colors.black.withValues(alpha: 0.2),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: ListView.builder(
            itemCount: _filtrelenmisAlerjiBesinler.length,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemBuilder: (context, idx) {
              final besin = _filtrelenmisAlerjiBesinler[idx];
              final secili = _alerjikBesinIdleri.contains(besin.id);

              return GlassKart(
                borderRadius: 16,
                margin: const EdgeInsets.only(bottom: 8),
                borderColor: secili ? UygulamaRenkleri.hata : UygulamaRenkleri.glassKenarlik,
                backgroundGradients: secili
                    ? [
                        UygulamaRenkleri.hata.withValues(alpha: 0.08),
                        UygulamaRenkleri.hata.withValues(alpha: 0.01),
                      ]
                    : null,
                padding: EdgeInsets.zero,
                child: ListTile(
                  dense: true,
                  title: Text(
                    besin.isim,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: secili ? UygulamaRenkleri.hata : Colors.white,
                    ),
                  ),
                  subtitle: Text(
                    besin.kategori,
                    style: const TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 11),
                  ),
                  trailing: Checkbox(
                    value: secili,
                    activeColor: UygulamaRenkleri.hata,
                    checkColor: Colors.white,
                    onChanged: (val) {
                      HapticFeedback.lightImpact();
                      setState(() {
                        if (val == true) {
                          _alerjikBesinIdleri.add(besin.id);
                        } else {
                          _alerjikBesinIdleri.remove(besin.id);
                        }
                      });
                    },
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [UygulamaRenkleri.vurgu, UygulamaRenkleri.birincil],
                ),
              ),
              child: ElevatedButton(
                onPressed: _yapayZekaHesapla,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text(
                  'Hesaplamaya Geç',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _yapayZekaHesaplamaArayuzu() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassKart(
            borderRadius: 28,
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: UygulamaRenkleri.vurgu, size: 54),
                const SizedBox(height: 16),
                const Text(
                  'Yapay Zeka Analizi Tamamlandı',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'Hedef: $_secilenHedef',
                  style: const TextStyle(color: UygulamaRenkleri.vurgu, fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Divider(color: Colors.white.withValues(alpha: 0.08), height: 24),
                ),
                _aiVeriSatiri('Bazal Metabolizma Hızı (BMR)', '${_bmr.toInt()} kcal'),
                const SizedBox(height: 12),
                _aiVeriSatiri('Günlük Harcanan Enerji (TDEE)', '${_tdee.toInt()} kcal'),
                const SizedBox(height: 12),
                _aiVeriSatiri('Hedeflenen Günlük Kalori', '${_hedefKalori.toInt()} kcal', vurgula: true),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Divider(color: Colors.white.withValues(alpha: 0.08), height: 28),
                ),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Önerilen Günlük Makrolar:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _makroDetay('Protein', '${_hedefProtein.toInt()}g', UygulamaRenkleri.birincil),
                    _makroDetay('Karb.', '${_hedefKarbonhidrat.toInt()}g', Colors.amberAccent),
                    _makroDetay('Yağ', '${_hedefYag.toInt()}g', UygulamaRenkleri.ikincil),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [UygulamaRenkleri.vurgu, UygulamaRenkleri.birincil],
              ),
              boxShadow: [
                BoxShadow(
                  color: UygulamaRenkleri.vurgu.withValues(alpha: 0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: _devamEtBesinSecimi,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Besin Planlamaya Geç', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _aiVeriSatiri(String etiket, String deger, {bool vurgula = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(etiket, style: const TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 13)),
        Text(
          deger,
          style: TextStyle(
            color: vurgula ? UygulamaRenkleri.vurgu : Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: vurgula ? 16 : 14,
          ),
        ),
      ],
    );
  }

  Widget _makroDetay(String baslik, String deger, Color renk) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: renk.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            Text(deger, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: renk)),
            const SizedBox(height: 4),
            Text(baslik, style: const TextStyle(fontSize: 11, color: UygulamaRenkleri.metinIkincil)),
          ],
        ),
      ),
    );
  }

  Widget _besinSecimArayuzu() {
    final isLastDay = _currentWorkingDay == _toplamGunSayisi;

    double gunlukCal = 0;
    double gunlukProt = 0;
    double gunlukCarb = 0;
    double gunlukYag = 0;

    for (var id in _currentDaySecilenIdler) {
      final besin = _tumBesinler.firstWhere((b) => b.id == id);
      final gram = _currentDayBesinGramlar[id] ?? 100.0;
      final deg = besin.degerleriHesapla(gram);
      gunlukCal += deg['kalori'] ?? 0;
      gunlukProt += deg['protein'] ?? 0;
      gunlukCarb += deg['karbonhidrat'] ?? 0;
      gunlukYag += deg['yag'] ?? 0;
    }

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          color: Colors.black.withValues(alpha: 0.2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$_currentWorkingDay. Gün Öğünleri',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              Text(
                '$_currentWorkingDay / $_toplamGunSayisi Gün',
                style: const TextStyle(fontSize: 13, color: UygulamaRenkleri.vurgu, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              onPressed: _otomatikDoldur,
              icon: const Icon(Icons.auto_awesome_rounded, color: UygulamaRenkleri.vurgu, size: 18),
              label: const Text(
                'Günü Yapay Zeka ile Otomatik Doldur',
                style: TextStyle(color: UygulamaRenkleri.vurgu, fontWeight: FontWeight.bold, fontSize: 13),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: UygulamaRenkleri.vurgu, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: GlassKart(
            borderRadius: 24,
            padding: const EdgeInsets.all(16),
            borderColor: Colors.white.withValues(alpha: 0.05),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bugün Eklenen Besin Değerleri Toplamı:',
                  style: TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 11, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _gunlukMakroKutusu('Kalori', '${gunlukCal.toInt()} / ${_hedefKalori.toInt()}', 'kcal', UygulamaRenkleri.vurgu),
                    _gunlukMakroKutusu('Protein', '${gunlukProt.toInt()} / ${_hedefProtein.toInt()}', 'g', UygulamaRenkleri.birincil),
                    _gunlukMakroKutusu('Karb.', '${gunlukCarb.toInt()} / ${_hedefKarbonhidrat.toInt()}', 'g', Colors.amberAccent),
                    _gunlukMakroKutusu('Yağ', '${gunlukYag.toInt()} / ${_hedefYag.toInt()}', 'g', UygulamaRenkleri.ikincil),
                  ],
                ),
              ],
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: TextField(
            controller: _aramaDenetleyici,
            decoration: InputDecoration(
              hintText: 'Besin ara... (örn: Yumurta, Tavuk)',
              prefixIcon: const Icon(Icons.search, color: UygulamaRenkleri.metinIkincil),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: UygulamaRenkleri.vurgu, width: 1.5),
              ),
              filled: true,
              fillColor: Colors.black.withValues(alpha: 0.2),
              contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            ),
          ),
        ),
        const SizedBox(height: 10),

        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _kategoriler.length,
            itemBuilder: (context, index) {
              final kat = _kategoriler[index];
              final secili = _seciliKategori == kat;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0, bottom: 4.0),
                child: ChoiceChip(
                  label: Text(kat),
                  selected: secili,
                  selectedColor: UygulamaRenkleri.vurgu,
                  backgroundColor: Colors.white.withValues(alpha: 0.05),
                  labelStyle: TextStyle(
                    color: secili ? Colors.black : Colors.white,
                    fontWeight: secili ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onSelected: (val) {
                    HapticFeedback.lightImpact();
                    if (val) setState(() => _seciliKategori = kat);
                  },
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),

        Expanded(
          child: ListView.builder(
            itemCount: _filtrelenmisBesinler.length,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
            itemBuilder: (context, idx) {
              final besin = _filtrelenmisBesinler[idx];
              final isAllergen = _alerjikBesinIdleri.contains(besin.id);
              final secili = !isAllergen && _currentDaySecilenIdler.contains(besin.id);
              final gram = _currentDayBesinGramlar[besin.id] ?? 100.0;

              return AnimasyonluListeElemani(
                index: idx,
                child: GlassKart(
                  borderRadius: 16,
                  margin: const EdgeInsets.only(bottom: 8),
                  borderColor: isAllergen
                      ? Colors.red.withValues(alpha: 0.2)
                      : secili
                          ? UygulamaRenkleri.vurgu
                          : UygulamaRenkleri.glassKenarlik,
                  backgroundGradients: isAllergen
                      ? [
                          Colors.red.withValues(alpha: 0.05),
                          Colors.red.withValues(alpha: 0.01),
                        ]
                      : secili
                          ? [
                              UygulamaRenkleri.vurgu.withValues(alpha: 0.08),
                              UygulamaRenkleri.vurgu.withValues(alpha: 0.01),
                            ]
                          : null,
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    dense: true,
                    onTap: isAllergen ? null : () => _gramajDiyaloguGoster(besin),
                    leading: Checkbox(
                      value: secili,
                      activeColor: UygulamaRenkleri.vurgu,
                      checkColor: Colors.black,
                      onChanged: isAllergen
                          ? null
                          : (val) {
                              HapticFeedback.lightImpact();
                              if (val == true) {
                                _gramajDiyaloguGoster(besin);
                              } else {
                                setState(() {
                                  _currentDaySecilenIdler.remove(besin.id);
                                });
                              }
                            },
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            besin.isim,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isAllergen
                                  ? Colors.redAccent.withValues(alpha: 0.6)
                                  : secili
                                      ? UygulamaRenkleri.vurgu
                                      : Colors.white,
                            ),
                          ),
                        ),
                        if (isAllergen)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: UygulamaRenkleri.hata.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Alerjen',
                              style: TextStyle(color: UygulamaRenkleri.hata, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                      ],
                    ),
                    subtitle: Text(
                      '100g için: ${besin.kalori.toInt()} kcal | P: ${besin.protein}g | K: ${besin.karbonhidrat}g',
                      style: TextStyle(
                        color: isAllergen ? Colors.redAccent.withValues(alpha: 0.3) : UygulamaRenkleri.metinIkincil,
                        fontSize: 11,
                      ),
                    ),
                    trailing: secili
                        ? Text(
                            '${gram.toInt()}g',
                            style: const TextStyle(color: UygulamaRenkleri.vurgu, fontWeight: FontWeight.bold),
                          )
                        : null,
                  ),
                ),
              );
            },
          ),
        ),

        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: UygulamaRenkleri.arkaPlan.withValues(alpha: 0.95),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, -4))
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    colors: isLastDay
                        ? [UygulamaRenkleri.basari, UygulamaRenkleri.vurgu]
                        : [UygulamaRenkleri.vurgu, UygulamaRenkleri.birincil],
                  ),
                ),
                child: ElevatedButton(
                  onPressed: _gunlukKaydet,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    isLastDay ? 'Programı Tamamla' : '$_currentWorkingDay. Günü Kaydet',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _gunlukMakroKutusu(String baslik, String deger, String birim, Color renk) {
    return Column(
      children: [
        Text(deger, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: renk)),
        Text('$birim $baslik', style: const TextStyle(fontSize: 9, color: UygulamaRenkleri.metinIkincil)),
      ],
    );
  }

  Future<void> _otomatikDoldur() async {
    HapticFeedback.mediumImpact();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: GlassKart(
          borderRadius: 24,
          padding: EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: UygulamaRenkleri.vurgu),
              SizedBox(height: 16),
              Text('Yapay Zeka hazırlanıyor...', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final apiKey = await GeminiServisi.getApiKey();
      navigator.pop();
      
      if (apiKey.isNotEmpty) {
        _geminiIleDoldur(apiKey);
      } else {
        throw Exception('API Anahtarı bulunamadı.');
      }
    } catch (e) {
      if (mounted) {
        navigator.pop();
        messenger.showSnackBar(
          SnackBar(
            content: Text('Yapay zeka başlatılamadı: $e. Yerel plana geçiliyor...'),
            backgroundColor: UygulamaRenkleri.hata,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        _yerelOtomatikDoldur();
      }
    }
  }

  Future<void> _geminiIleDoldur(String apiKey) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: GlassKart(
          borderRadius: 24,
          padding: EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: UygulamaRenkleri.vurgu),
              SizedBox(height: 16),
              Text('Gemini günlük beslenmenizi hazırlıyor...', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );

    try {
      final userProfile = await _userProfileGetir();
      final String nutritionHedef = _secilenHedef ?? 'Kilo koruma';
      
      final availableFoods = _tumBesinler
          .where((b) => !_alerjikBesinIdleri.contains(b.id))
          .map((b) => {
                'isim': b.isim,
                'kategori': b.kategori,
                'kalori': b.kalori,
                'protein': b.protein,
                'karbonhidrat': b.karbonhidrat,
                'yag': b.yag,
              })
          .toList();

      final responseJson = await GeminiServisi.generateDailyNutrition(
        apiKey: apiKey,
        userProfile: userProfile,
        hedef: nutritionHedef,
        gunNo: _currentWorkingDay,
        targetCal: _hedefKalori,
        targetProt: _hedefProtein,
        targetCarb: _hedefKarbonhidrat,
        targetFat: _hedefYag,
        availableFoods: availableFoods,
      );

      if (mounted) Navigator.pop(context);

      final List<dynamic> besinlerList = responseJson['besinler'] ?? [];
      final Map<String, double> tempGramlar = {};
      final Set<String> tempSecilenIdler = {};

      for (var item in besinlerList) {
        if (item is Map<String, dynamic>) {
          final String? isim = item['isim']?.toString().trim();
          final double? miktar = double.tryParse(item['miktar']?.toString() ?? '');
          if (isim != null && miktar != null && miktar > 0) {
            final matchedFood = _tumBesinler.firstWhere(
              (b) => b.isim.toLowerCase() == isim.toLowerCase() && !_alerjikBesinIdleri.contains(b.id),
              orElse: () => Besin(id: '', isim: '', kategori: '', kalori: 0, protein: 0, karbonhidrat: 0, yag: 0),
            );
            if (matchedFood.id.isNotEmpty) {
              tempSecilenIdler.add(matchedFood.id);
              tempGramlar[matchedFood.id] = miktar;
            }
          }
        }
      }

      if (tempSecilenIdler.isEmpty) {
        throw Exception('Gemini tarafından veritabanındaki besinlerle eşleşen yiyecek bulunamadı.');
      }

      setState(() {
        _currentDaySecilenIdler.clear();
        _currentDayBesinGramlar.clear();
        _currentDaySecilenIdler.addAll(tempSecilenIdler);
        _currentDayBesinGramlar.addAll(tempGramlar);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Yapay Zeka beslenme programı başarıyla oluşturuldu!'),
            backgroundColor: UygulamaRenkleri.basari,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      debugPrint('Gemini beslenme planı oluşturma hatası: $e');
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Yapay zeka oluşturma hatası: $e. Yerel plana geçiliyor...'),
            backgroundColor: UygulamaRenkleri.hata,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        _yerelOtomatikDoldur();
      }
    }
  }

  void _yerelOtomatikDoldur() {
    final nonAllergens = _tumBesinler.where((b) => !_alerjikBesinIdleri.contains(b.id)).toList();
    if (nonAllergens.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Hata: Seçilebilecek besin bulunamadı. Lütfen alerjenlerinizi kontrol edin.'),
          backgroundColor: UygulamaRenkleri.hata,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    final meatFoods = nonAllergens.where((b) => 
      b.kategori == 'Et ve Kümes Hayvanları' || b.kategori == 'Balık ve Deniz Ürünleri'
    ).toList();
    
    final carbFoods = nonAllergens.where((b) => 
      b.kategori == 'Tahıllar ve Baklagiller'
    ).toList();

    final fatFoods = nonAllergens.where((b) => 
      b.kategori == 'Kuruyemişler ve Tohumlar' || b.kategori == 'Yağlar ve Soslar'
    ).toList();

    final dairyFoods = nonAllergens.where((b) => 
      b.kategori == 'Yumurta ve Süt Ürünleri'
    ).toList();

    final fruitVegFoods = nonAllergens.where((b) => 
      b.kategori == 'Sebzeler' || b.kategori == 'Meyveler'
    ).toList();

    List<String> meatPrefs;
    List<String> carbPrefs;
    List<String> fatPrefs;
    List<String> dairyPrefs;
    List<String> fruitVegPrefs;

    switch (_currentWorkingDay) {
      case 1:
        meatPrefs = ['tavuk göğsü', 'hindi', 'dana bonfile', 'ton balığı', 'somon'];
        carbPrefs = ['yulaf ezmesi', 'pirinç pilavı', 'makarna', 'bulgur', 'patates'];
        fatPrefs = ['badem', 'fıstık ezmesi', 'ceviz', 'zeytinyağı'];
        dairyPrefs = ['yumurta', 'lor peyniri', 'süzme peynir', 'yoğurt', 'süt'];
        fruitVegPrefs = ['muz', 'brokoli', 'elma', 'ıspanak'];
        break;
      case 2:
        meatPrefs = ['hindi', 'ton balığı', 'tavuk göğsü', 'somon', 'dana bonfile'];
        carbPrefs = ['pirinç pilavı', 'makarna', 'bulgur', 'patates', 'yulaf ezmesi'];
        fatPrefs = ['ceviz', 'zeytinyağı', 'badem', 'fıstık ezmesi'];
        dairyPrefs = ['lor peyniri', 'yoğurt', 'yumurta', 'süzme peynir', 'süt'];
        fruitVegPrefs = ['elma', 'ıspanak', 'muz', 'brokoli'];
        break;
      case 3:
        meatPrefs = ['ton balığı', 'somon', 'dana bonfile', 'tavuk göğsü', 'hindi'];
        carbPrefs = ['makarna', 'bulgur', 'patates', 'yulaf ezmesi', 'pirinç pilavı'];
        fatPrefs = ['fıstık ezmesi', 'badem', 'zeytinyağı', 'ceviz'];
        dairyPrefs = ['süzme peynir', 'süt', 'yoğurt', 'yumurta', 'lor peyniri'];
        fruitVegPrefs = ['muz', 'salatalık', 'elma', 'brokoli'];
        break;
      case 4:
        meatPrefs = ['dana bonfile', 'somon', 'tavuk göğsü', 'hindi', 'ton balığı'];
        carbPrefs = ['bulgur', 'patates', 'yulaf ezmesi', 'pirinç pilavı', 'makarna'];
        fatPrefs = ['zeytinyağı', 'ceviz', 'fıstık ezmesi', 'badem'];
        dairyPrefs = ['yoğurt', 'yumurta', 'lor peyniri', 'süzme peynir', 'süt'];
        fruitVegPrefs = ['elma', 'domates', 'muz', 'ıspanak'];
        break;
      case 5:
        meatPrefs = ['somon', 'tavuk göğsü', 'hindi', 'dana bonfile', 'ton balığı'];
        carbPrefs = ['patates', 'yulaf ezmesi', 'pirinç pilavı', 'makarna', 'bulgur'];
        fatPrefs = ['badem', 'zeytinyağı', 'ceviz', 'fıstık ezmesi'];
        dairyPrefs = ['süt', 'lor peyniri', 'yoğurt', 'yumurta', 'süzme peynir'];
        fruitVegPrefs = ['muz', 'brokoli', 'elma', 'salatalık'];
        break;
      case 6:
        meatPrefs = ['tavuk göğsü', 'ton balığı', 'hindi', 'somon', 'dana bonfile'];
        carbPrefs = ['yulaf ezmesi', 'makarna', 'pirinç pilavı', 'bulgur', 'patates'];
        fatPrefs = ['ceviz', 'fıstık ezmesi', 'badem', 'zeytinyağı'];
        dairyPrefs = ['yumurta', 'süzme peynir', 'yoğurt', 'lor peyniri', 'süt'];
        fruitVegPrefs = ['elma', 'ıspanak', 'muz', 'domates'];
        break;
      default:
        meatPrefs = ['hindi', 'somon', 'tavuk göğsü', 'ton balığı', 'dana bonfile'];
        carbPrefs = ['pirinç pilavı', 'bulgur', 'yulaf ezmesi', 'makarna', 'patates'];
        fatPrefs = ['zeytinyağı', 'badem', 'fıstık ezmesi', 'ceviz'];
        dairyPrefs = ['lor peyniri', 'yumurta', 'süzme peynir', 'yoğurt', 'süt'];
        fruitVegPrefs = ['muz', 'salatalık', 'elma', 'brokoli'];
    }

    Besin? selectedMeat = _bestMatch(meatFoods, meatPrefs);
    Besin? selectedCarb = _bestMatch(carbFoods, carbPrefs);
    Besin? selectedFat = _bestMatch(fatFoods, fatPrefs);
    Besin? selectedDairy = _bestMatch(dairyFoods, dairyPrefs);
    Besin? selectedFruitVeg = _bestMatch(fruitVegFoods, fruitVegPrefs);

    selectedMeat ??= meatFoods.isNotEmpty ? meatFoods.first : null;
    selectedCarb ??= carbFoods.isNotEmpty ? carbFoods.first : null;
    selectedFat ??= fatFoods.isNotEmpty ? fatFoods.first : null;
    selectedDairy ??= dairyFoods.isNotEmpty ? dairyFoods.first : null;
    selectedFruitVeg ??= fruitVegFoods.isNotEmpty ? fruitVegFoods.first : null;

    final List<Besin> activeFoods = [];
    final Map<String, double> weights = {};

    if (selectedMeat != null) { activeFoods.add(selectedMeat); weights[selectedMeat.id] = 150.0; }
    if (selectedCarb != null) { activeFoods.add(selectedCarb); weights[selectedCarb.id] = 150.0; }
    if (selectedDairy != null) { activeFoods.add(selectedDairy); weights[selectedDairy.id] = 100.0; }
    if (selectedFat != null) { activeFoods.add(selectedFat); weights[selectedFat.id] = 25.0; }
    if (selectedFruitVeg != null) { activeFoods.add(selectedFruitVeg); weights[selectedFruitVeg.id] = 100.0; }

    if (activeFoods.isEmpty) return;

    final double targetP = _hedefProtein;
    final double targetC = _hedefKarbonhidrat;
    final double targetF = _hedefYag;

    for (int i = 0; i < 100; i++) {
      double curP = 0;
      double curC = 0;
      double curF = 0;

      for (var b in activeFoods) {
        final w = weights[b.id]!;
        final ratio = w / 100.0;
        curP += b.protein * ratio;
        curC += b.karbonhidrat * ratio;
        curF += b.yag * ratio;
      }

      final errP = targetP - curP;
      final errC = targetC - curC;
      final errF = targetF - curF;

      if (errP.abs() < 1.0 && errC.abs() < 1.0 && errF.abs() < 1.0) {
        break;
      }

      if (selectedMeat != null && selectedMeat.protein > 0) {
        double currentW = weights[selectedMeat.id]!;
        currentW += errP * (100.0 / selectedMeat.protein) * 0.4;
        weights[selectedMeat.id] = currentW.clamp(60.0, 350.0);
      }

      if (selectedCarb != null && selectedCarb.karbonhidrat > 0) {
        double currentW = weights[selectedCarb.id]!;
        currentW += errC * (100.0 / selectedCarb.karbonhidrat) * 0.4;
        weights[selectedCarb.id] = currentW.clamp(60.0, 450.0);
      }

      if (selectedFat != null && selectedFat.yag > 0) {
        double currentW = weights[selectedFat.id]!;
        currentW += errF * (100.0 / selectedFat.yag) * 0.4;
        weights[selectedFat.id] = currentW.clamp(10.0, 80.0);
      }

      if (selectedDairy != null && selectedDairy.protein > 0) {
        double currentW = weights[selectedDairy.id]!;
        currentW += errP * (100.0 / selectedDairy.protein) * 0.1;
        weights[selectedDairy.id] = currentW.clamp(50.0, 200.0);
      }
    }

    setState(() {
      _currentDaySecilenIdler.clear();
      _currentDayBesinGramlar.clear();

      for (var entry in weights.entries) {
        final roundedWeight = entry.value.round();
        _currentDaySecilenIdler.add(entry.key);
        _currentDayBesinGramlar[entry.key] = roundedWeight.toDouble();
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Yapay zeka bu gün için dengeli ve alerjensiz bir beslenme planı oluşturdu.'),
        backgroundColor: UygulamaRenkleri.basari,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Besin? _bestMatch(List<Besin> foods, List<String> keywords) {
    for (var keyword in keywords) {
      for (var food in foods) {
        if (food.isim.toLowerCase() == keyword || food.isim.toLowerCase().contains(keyword)) {
          return food;
        }
      }
    }
    return foods.isNotEmpty ? foods.first : null;
  }
}
