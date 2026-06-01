import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../../cekirdek/tema/glass_kart.dart';
import '../../../cekirdek/tema/animasyonlu_liste_elemani.dart';
import '../../../cekirdek/tema/sayfa_gecisleri.dart';
import '../../antrenman/saglayicilar/antrenman_saglayici.dart';
import '../../antrenman/widgetlar/insan_vucudu_widget.dart';
import '../../../modeller/egzersiz_modeli.dart';
import '../../beslenme/ekranlar/beslenme_program_olusturma_ekrani.dart';
import '../../../cekirdek/database_seeder.dart';
import '../../../cekirdek/servisler/gemini_servisi.dart';

class FitnessProgramOlusturmaEkrani extends StatefulWidget {
  final bool isCombined;
  final String? hedef;

  const FitnessProgramOlusturmaEkrani({
    super.key,
    required this.isCombined,
    this.hedef,
  });

  @override
  State<FitnessProgramOlusturmaEkrani> createState() => _FitnessProgramOlusturmaEkraniState();
}

class _FitnessProgramOlusturmaEkraniState extends State<FitnessProgramOlusturmaEkrani> {
  int _calismaGunSayisi = 4;
  int _dinlenmeGunSayisi = 3;
  int _currentStep = 1; // 1: Gun Sayisi Secimi, 2: Gunluk Egzersiz Secimi
  int _currentWorkingDay = 1;

  final Map<int, List<Egzersiz>> _gunlukSecimler = {};
  final Set<String> _currentDaySecilenIdler = {};
  Egzersiz? _sonTiklananEgzersiz;
  String _seciliKategori = 'Tümü';

  final List<String> _kategoriler = [
    'Tümü',
    'Göğüs',
    'Sırt',
    'Biceps',
    'Triceps',
    'Omuz',
    'Üst Bacak',
    'Kalf',
    'Karın'
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await DatabaseSeeder.omuzlariEkle();
      if (mounted) {
        context.read<AntrenmanSaglayici>().egzersizleriGetir();
      }
    });
  }

  void _devamEt() {
    HapticFeedback.mediumImpact();
    setState(() {
      _currentStep = 2;
      _currentWorkingDay = 1;
      _currentDaySecilenIdler.clear();
      _sonTiklananEgzersiz = null;
    });
  }

  void _gunlukKaydet(List<Egzersiz> tumEgzersizler) {
    HapticFeedback.mediumImpact();
    if (_currentDaySecilenIdler.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Lütfen bugün için en az 1 hareket seçin.'),
          backgroundColor: UygulamaRenkleri.hata,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    final secilenEgzersizler = tumEgzersizler
        .where((e) => _currentDaySecilenIdler.contains(e.id))
        .toList();
    _gunlukSecimler[_currentWorkingDay] = secilenEgzersizler;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$_currentWorkingDay. Gün kaydedildi.'),
        backgroundColor: UygulamaRenkleri.basari,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 1),
      ),
    );

    if (_currentWorkingDay < _calismaGunSayisi) {
      setState(() {
        _currentWorkingDay++;
        _currentDaySecilenIdler.clear();
        _sonTiklananEgzersiz = null;
      });
    } else {
      _programiTamamla();
    }
  }

  Future<void> _programiTamamla() async {
    final kullanici = FirebaseAuth.instance.currentUser;
    if (kullanici == null) return;

    if (widget.isCombined) {
      final programIsmi = '${widget.hedef ?? "Birleşik"} Fitness Programı';
      
      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);

      try {
        final docRef = await _saveToFirestore(kullanici.uid, programIsmi);
        messenger.showSnackBar(
          SnackBar(
            content: const Text('Fitness programı kaydedildi! Beslenme programı oluşturmaya geçiliyor...'),
            backgroundColor: UygulamaRenkleri.basari,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        navigator.pushReplacement(
          SayfaGecisi.olustur(BeslenmeProgramOlusturmaEkrani(
            isCombined: true,
            fitnessProgramId: docRef.id,
            fitnessHedef: widget.hedef,
          )),
        );
      } catch (e) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Fitness programı kaydedilirken hata oldu: $e'),
            backgroundColor: UygulamaRenkleri.hata,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } else {
      final textController = TextEditingController(text: 'Benim Fitness Programım');
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: UygulamaRenkleri.yuzey,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text(
            'Programa İsim Verin',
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
                try {
                  await _saveToFirestore(kullanici.uid, isim);
                  messenger.showSnackBar(
                    SnackBar(
                      content: const Text('Program başarıyla kaydedildi!'),
                      backgroundColor: UygulamaRenkleri.basari,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                  navigator.pop(true);
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Program kaydedilirken hata oluştu: $e'),
                      backgroundColor: UygulamaRenkleri.hata,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                }
              },
              child: const Text('Kaydet', style: TextStyle(color: UygulamaRenkleri.birincil, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }
  }

  Future<DocumentReference> _saveToFirestore(String uid, String programIsmi) async {
    final Map<String, dynamic> gunlerMap = {};
    _gunlukSecimler.forEach((gunNo, egzersizler) {
      gunlerMap[gunNo.toString()] = {
        'egzersizler': egzersizler.map((e) => {
          'id': e.id,
          'isim': e.isim,
          'kasEtkisi': e.kasEtkisi,
        }).toList(),
      };
    });

    return await FirebaseFirestore.instance.collection('programlar').add({
      'kullaniciId': uid,
      'isim': programIsmi,
      'tip': 'fitness',
      'calisilanGunSayisi': _calismaGunSayisi,
      'dinlenilenGunSayisi': _dinlenmeGunSayisi,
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

  Future<void> _otomatikProgramOlustur(List<Egzersiz> tumEgzersizler) async {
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
              CircularProgressIndicator(color: UygulamaRenkleri.birincil),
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
      navigator.pop(); // Close loading dialog
      
      if (apiKey.isNotEmpty) {
        _geminiIleProgramOlustur(tumEgzersizler, apiKey);
      } else {
        throw Exception('API Anahtarı bulunamadı.');
      }
    } catch (e) {
      if (mounted) {
        navigator.pop(); // Close loading dialog if still open
        messenger.showSnackBar(
          SnackBar(
            content: Text('Yapay zeka başlatılamadı: $e. Yerel plana geçiliyor...'),
            backgroundColor: UygulamaRenkleri.hata,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        _otomatikProgramOlusturSecenekleriGoster(tumEgzersizler);
      }
    }
  }

  Future<void> _geminiIleProgramOlustur(List<Egzersiz> tumEgzersizler, String apiKey) async {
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
              CircularProgressIndicator(color: UygulamaRenkleri.birincil),
              SizedBox(height: 16),
              Text('Gemini antrenman programını hazırlıyor...', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );

    try {
      final userProfile = await _userProfileGetir();
      final String fitnessHedef = widget.hedef ?? 'Bulk';
      final availableExercisesNames = tumEgzersizler.map((e) => e.isim).toList();

      final responseJson = await GeminiServisi.generateFitnessProgram(
        apiKey: apiKey,
        userProfile: userProfile,
        hedef: fitnessHedef,
        antrenmanGunleri: _calismaGunSayisi,
        availableExercises: availableExercisesNames,
      );

      if (mounted) Navigator.pop(context);

      final Map<String, dynamic> gunler = responseJson['gunler'] ?? {};
      _gunlukSecimler.clear();

      gunler.forEach((key, val) {
        final int? gunNo = int.tryParse(key);
        if (gunNo != null && val is List) {
          final List<Egzersiz> egzersizler = [];
          for (var item in val) {
            final String name = item.toString().trim();
            final match = tumEgzersizler.firstWhere(
              (e) => e.isim.toLowerCase() == name.toLowerCase(),
              orElse: () => Egzersiz(id: '', isim: '', aciklama: '', kasEtkisi: {}),
            );
            if (match.id.isNotEmpty) {
              egzersizler.add(match);
            }
          }
          if (egzersizler.isNotEmpty) {
            _gunlukSecimler[gunNo] = egzersizler;
          }
        }
      });

      if (_gunlukSecimler.isEmpty) {
        throw Exception('Gemini tarafından geçerli egzersiz seçilemedi.');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Yapay Zeka programı başarıyla oluşturuldu!'),
            backgroundColor: UygulamaRenkleri.basari,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        _programiTamamla();
      }
    } catch (e) {
      debugPrint('Gemini program oluşturma hatası: $e');
      if (mounted) {
        Navigator.pop(context); // Close loading dialog if still open
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Yapay zeka oluşturma hatası: $e. Yerel plana geçiliyor...'),
            backgroundColor: UygulamaRenkleri.hata,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        _otomatikProgramOlusturSecenekleriGoster(tumEgzersizler);
      }
    }
  }

  void _otomatikProgramOlusturSecenekleriGoster(List<Egzersiz> tumEgzersizler) {
    if (tumEgzersizler.isEmpty) return;

    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: UygulamaRenkleri.arkaPlan,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
          ),
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Otomatik Program Türü',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                _otomatikSecenekButonu('Tüm Vücut (Full Body)', () {
                  Navigator.pop(context);
                  Future.delayed(const Duration(milliseconds: 150), () {
                    if (mounted) _otomatikOlusumuUygula(tumEgzersizler, 'full_body');
                  });
                }),
                _otomatikSecenekButonu('Bölgesel Split (Split)', () {
                  Navigator.pop(context);
                  Future.delayed(const Duration(milliseconds: 150), () {
                    if (mounted) _otomatikOlusumuUygula(tumEgzersizler, 'split');
                  });
                }),
                _otomatikSecenekButonu('İtiş / Çekiş / Bacak (Push-Pull-Legs)', () {
                  Navigator.pop(context);
                  Future.delayed(const Duration(milliseconds: 150), () {
                    if (mounted) _otomatikOlusumuUygula(tumEgzersizler, 'ppl');
                  });
                }),
                _otomatikSecenekButonu('Üst / Alt Vücut (Upper-Lower)', () {
                  Navigator.pop(context);
                  Future.delayed(const Duration(milliseconds: 150), () {
                    if (mounted) _otomatikOlusumuUygula(tumEgzersizler, 'upper_lower');
                  });
                }),
                _otomatikSecenekButonu('Güç ve Kuvvet (Strength)', () {
                  Navigator.pop(context);
                  Future.delayed(const Duration(milliseconds: 150), () {
                    if (mounted) _otomatikOlusumuUygula(tumEgzersizler, 'strength');
                  });
                }),
              ],
            ),
        );
      },
    );
  }

  Widget _otomatikSecenekButonu(String baslik, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: GlassKart(
        borderRadius: 16,
        padding: EdgeInsets.zero,
        borderColor: Colors.white.withValues(alpha: 0.05),
        child: ElevatedButton(
          onPressed: () {
            HapticFeedback.lightImpact();
            onPressed();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: Text(baslik, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  void _otomatikOlusumuUygula(List<Egzersiz> tumEgzersizler, String type) {
    final Map<String, List<Egzersiz>> katMap = {};
    for (var egzersiz in tumEgzersizler) {
      for (var kas in egzersiz.kasEtkisi.keys) {
        String mainKat = kas;
        if (kas.contains('Göğüs')) mainKat = 'Göğüs';
        katMap.putIfAbsent(mainKat, () => []).add(egzersiz);
      }
    }

    List<Egzersiz> getSpecificEgzersizler(List<String> keywords, String fallbackCategory, int limit) {
      final List<Egzersiz> results = [];
      for (var kw in keywords) {
        for (var e in tumEgzersizler) {
          if (e.isim.toLowerCase().contains(kw.toLowerCase()) && !results.any((r) => r.id == e.id)) {
            results.add(e);
            if (results.length >= limit) break;
          }
        }
        if (results.length >= limit) break;
      }
      if (results.length < limit) {
        final catList = katMap[fallbackCategory] ?? [];
        for (var e in catList) {
          if (!results.any((r) => r.id == e.id)) {
            results.add(e);
            if (results.length >= limit) break;
          }
        }
      }
      return results.take(limit).toList();
    }

    _gunlukSecimler.clear();

    for (int day = 1; day <= _calismaGunSayisi; day++) {
      List<Egzersiz> dayList = [];
      if (type == 'full_body') {
        dayList.addAll(getSpecificEgzersizler(['bench press', 'chest press'], 'Göğüs', 2));
        dayList.addAll(getSpecificEgzersizler(['barbell row', 'lat pulldown', 'seated cable row'], 'Sırt', 2));
        dayList.addAll(getSpecificEgzersizler(['military press', 'lateral raise', 'shoulder press'], 'Omuz', 2));
        dayList.addAll(getSpecificEgzersizler(['squat', 'leg press', 'lunges'], 'Üst Bacak', 2));
        dayList.addAll(getSpecificEgzersizler(['plank', 'crunch'], 'Karın', 1));
      } else if (type == 'split') {
        final cycle = (day - 1) % 4;
        if (cycle == 0) {
          dayList.addAll(getSpecificEgzersizler(['bench press', 'incline dumbbell', 'fly', 'crossover', 'press'], 'Göğüs', 5));
          dayList.addAll(getSpecificEgzersizler(['pushdown', 'skull', 'extension', 'dips'], 'Triceps', 3));
        } else if (cycle == 1) {
          dayList.addAll(getSpecificEgzersizler(['pull-up', 'pulldown', 'row', 'deadlift'], 'Sırt', 4));
          dayList.addAll(getSpecificEgzersizler(['barbell curl', 'z bar', 'hammer', 'preacher'], 'Biceps', 3));
        } else if (cycle == 2) {
          dayList.addAll(getSpecificEgzersizler(['shoulder press', 'lateral raise', 'front raise', 'military', 'shrug'], 'Omuz', 4));
          dayList.addAll(getSpecificEgzersizler(['squat', 'leg press', 'extension', 'romanian'], 'Üst Bacak', 3));
          dayList.addAll(getSpecificEgzersizler(['calf raise'], 'Kalf', 1));
        } else {
          dayList.addAll(getSpecificEgzersizler(['crunch', 'plank', 'leg raise', 'twist', 'rollout'], 'Karın', 5));
        }
      } else if (type == 'ppl') {
        final cycle = (day - 1) % 3;
        if (cycle == 0) {
          dayList.addAll(getSpecificEgzersizler(['bench press', 'incline', 'fly', 'crossover'], 'Göğüs', 4));
          dayList.addAll(getSpecificEgzersizler(['military', 'lateral', 'front'], 'Omuz', 2));
          dayList.addAll(getSpecificEgzersizler(['pushdown', 'skull', 'dips'], 'Triceps', 2));
        } else if (cycle == 1) {
          dayList.addAll(getSpecificEgzersizler(['pull-up', 'pulldown', 'row', 'deadlift'], 'Sırt', 4));
          dayList.addAll(getSpecificEgzersizler(['barbell curl', 'z bar', 'hammer'], 'Biceps', 3));
        } else {
          dayList.addAll(getSpecificEgzersizler(['squat', 'leg press', 'extension', 'romanian'], 'Üst Bacak', 4));
          dayList.addAll(getSpecificEgzersizler(['calf raise'], 'Kalf', 1));
          dayList.addAll(getSpecificEgzersizler(['crunch', 'plank'], 'Karın', 2));
        }
      } else if (type == 'upper_lower') {
        final cycle = (day - 1) % 2;
        if (cycle == 0) {
          dayList.addAll(getSpecificEgzersizler(['bench press', 'incline', 'fly'], 'Göğüs', 3));
          dayList.addAll(getSpecificEgzersizler(['pull-up', 'pulldown', 'row'], 'Sırt', 3));
          dayList.addAll(getSpecificEgzersizler(['military', 'lateral'], 'Omuz', 2));
          dayList.addAll(getSpecificEgzersizler(['barbell curl'], 'Biceps', 1));
          dayList.addAll(getSpecificEgzersizler(['pushdown'], 'Triceps', 1));
        } else {
          dayList.addAll(getSpecificEgzersizler(['squat', 'leg press', 'extension', 'romanian'], 'Üst Bacak', 4));
          dayList.addAll(getSpecificEgzersizler(['calf raise'], 'Kalf', 2));
          dayList.addAll(getSpecificEgzersizler(['crunch', 'plank'], 'Karın', 2));
        }
      } else {
        dayList.addAll(getSpecificEgzersizler(['deadlift', 'bench press', 'row'], 'Sırt', 3));
        dayList.addAll(getSpecificEgzersizler(['squat', 'leg press'], 'Üst Bacak', 2));
        dayList.addAll(getSpecificEgzersizler(['military press'], 'Omuz', 1));
        dayList.addAll(getSpecificEgzersizler(['close-grip'], 'Triceps', 1));
      }

      _gunlukSecimler[day] = dayList.toSet().toList();
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$_calismaGunSayisi günlük antrenman programı otomatik oluşturuldu!'),
        backgroundColor: UygulamaRenkleri.birincil,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    _programiTamamla();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(widget.isCombined ? 'Fitness & Beslenme Hazırlığı' : 'Antrenman Programı Ekle'),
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
              Consumer<AntrenmanSaglayici>(
                builder: (context, saglayici, child) {
                  if (saglayici.yukleniyor) {
                    return const Center(child: CircularProgressIndicator(color: UygulamaRenkleri.birincil));
                  }

                  if (_currentStep == 1) {
                    return _gunSayisiSecimArayuzu(saglayici.egzersizler);
                  } else {
                    return _egzersizSecimArayuzu(saglayici.egzersizler);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gunSayisiSecimArayuzu(List<Egzersiz> tumEgzersizler) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [UygulamaRenkleri.birincil, UygulamaRenkleri.vurgu],
              ),
              boxShadow: [
                BoxShadow(
                  color: UygulamaRenkleri.birincil.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ElevatedButton.icon(
              onPressed: () => _otomatikProgramOlustur(tumEgzersizler),
              icon: const Icon(Icons.auto_awesome_rounded, color: Colors.black, size: 20),
              label: const Text('Otomatik Program Oluştur', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'Haftalık Planını Belirle',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          const Text(
            'Lütfen haftada kaç gün spor yapıp kaç gün dinleneceğinizi seçin.',
            style: TextStyle(fontSize: 14, color: UygulamaRenkleri.metinIkincil),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          GlassKart(
            borderRadius: 24,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Column(
              children: [
                Text(
                  '$_calismaGunSayisi Gün Antrenman / $_dinlenmeGunSayisi Gün Dinlenme',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 16),
                Slider(
                  value: _calismaGunSayisi.toDouble(),
                  min: 1,
                  max: 7,
                  divisions: 6,
                  activeColor: UygulamaRenkleri.birincil,
                  inactiveColor: Colors.white.withValues(alpha: 0.08),
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _calismaGunSayisi = val.toInt();
                      _dinlenmeGunSayisi = 7 - _calismaGunSayisi;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [UygulamaRenkleri.ikincil, Colors.deepPurpleAccent],
              ),
            ),
            child: ElevatedButton(
              onPressed: _devamEt,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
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

  Widget _egzersizSecimArayuzu(List<Egzersiz> tumEgzersizler) {
    final filtrelenmisEgzersizler = tumEgzersizler.where((egzersiz) {
      if (_seciliKategori == 'Tümü') return true;
      if (_seciliKategori == 'Göğüs') {
        return egzersiz.kasEtkisi.keys.any((k) => k.contains('Göğüs'));
      }
      return egzersiz.kasEtkisi.containsKey(_seciliKategori);
    }).toList();

    final isLastDay = _currentWorkingDay == _calismaGunSayisi;

    return Column(
      children: [
        // Progress header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          color: Colors.black.withValues(alpha: 0.2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$_currentWorkingDay. Gün Hareketleri',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              Text(
                '$_currentWorkingDay / $_calismaGunSayisi Gün',
                style: const TextStyle(fontSize: 13, color: UygulamaRenkleri.birincil, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),

        // Muscle map and details in Glassmorphic card
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: GlassKart(
            borderRadius: 24,
            padding: const EdgeInsets.all(16),
            borderColor: Colors.white.withValues(alpha: 0.05),
            child: SizedBox(
              height: 140,
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _sonTiklananEgzersiz?.isim ?? 'Hareket Seçin',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        if (_sonTiklananEgzersiz != null) ...[
                          const Text('Etkilenen Kaslar:', style: TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 11)),
                          const SizedBox(height: 4),
                          ..._sonTiklananEgzersiz!.kasEtkisi.entries.take(2).map((e) => Padding(
                                padding: const EdgeInsets.only(bottom: 2.0),
                                child: Text(
                                  '- ${e.key}: %${(e.value * 100).toInt()}',
                                  style: const TextStyle(color: UygulamaRenkleri.birincil, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              )),
                        ] else
                          const Text(
                            'Listedeki hareketlerden birini seçerek kas haritasını incele.',
                            style: TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 11),
                          ),
                      ],
                    ),
                  ),
                  const VerticalDivider(color: Colors.white10, width: 24),
                  Expanded(
                    flex: 3,
                    child: Center(
                      child: InsanVucuduWidget(
                        kasEtkisi: _sonTiklananEgzersiz?.kasEtkisi ?? {},
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Categories List (Choice Chips)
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
                  selectedColor: UygulamaRenkleri.birincil,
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
        const SizedBox(height: 8),

        // Exercises list (Glass list tiles)
        Expanded(
          child: ListView.builder(
            itemCount: filtrelenmisEgzersizler.length,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
            itemBuilder: (context, idx) {
              final egzersiz = filtrelenmisEgzersizler[idx];
              final secili = _currentDaySecilenIdler.contains(egzersiz.id);

              return AnimasyonluListeElemani(
                index: idx,
                child: GlassKart(
                  borderRadius: 16,
                  margin: const EdgeInsets.only(bottom: 8),
                  borderColor: secili ? UygulamaRenkleri.birincil : UygulamaRenkleri.glassKenarlik,
                  backgroundGradients: secili
                      ? [
                          UygulamaRenkleri.birincil.withValues(alpha: 0.08),
                          UygulamaRenkleri.birincil.withValues(alpha: 0.01),
                        ]
                      : null,
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    dense: true,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setState(() {
                        if (_currentDaySecilenIdler.contains(egzersiz.id)) {
                          _currentDaySecilenIdler.remove(egzersiz.id);
                        } else {
                          _currentDaySecilenIdler.add(egzersiz.id);
                        }
                        _sonTiklananEgzersiz = egzersiz;
                      });
                    },
                    leading: Checkbox(
                      value: secili,
                      activeColor: UygulamaRenkleri.birincil,
                      checkColor: Colors.black,
                      onChanged: (val) {
                        HapticFeedback.lightImpact();
                        setState(() {
                          if (val == true) {
                            _currentDaySecilenIdler.add(egzersiz.id);
                          } else {
                            _currentDaySecilenIdler.remove(egzersiz.id);
                          }
                          _sonTiklananEgzersiz = egzersiz;
                        });
                      },
                    ),
                    title: Text(
                      egzersiz.isim,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: secili ? UygulamaRenkleri.birincil : Colors.white,
                      ),
                    ),
                    subtitle: Text(
                      egzersiz.aciklama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 11),
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // Bottom Actions Bar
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
                        ? [UygulamaRenkleri.basari, UygulamaRenkleri.birincil]
                        : [UygulamaRenkleri.birincil, UygulamaRenkleri.vurgu],
                  ),
                ),
                child: ElevatedButton(
                  onPressed: () => _gunlukKaydet(tumEgzersizler),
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
}
