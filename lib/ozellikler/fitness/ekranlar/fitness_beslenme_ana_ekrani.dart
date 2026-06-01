import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../../cekirdek/tema/glass_kart.dart';
import '../../../cekirdek/tema/animasyonlu_liste_elemani.dart';
import '../../../cekirdek/tema/sayfa_gecisleri.dart';
import 'fitness_program_olusturma_ekrani.dart';

class FitnessBeslenmeAnaEkrani extends StatefulWidget {
  const FitnessBeslenmeAnaEkrani({super.key});

  @override
  State<FitnessBeslenmeAnaEkrani> createState() => _FitnessBeslenmeAnaEkraniState();
}

class _FitnessBeslenmeAnaEkraniState extends State<FitnessBeslenmeAnaEkrani> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _combinedProgramlar = [];

  // Multi-Selection State (For Deleting)
  bool _isSelectionMode = false;
  final Set<String> _selectedProgramNames = {};

  @override
  void initState() {
    super.initState();
    _programlariGetir();
  }

  Future<void> _programlariGetir() async {
    setState(() {
      _isLoading = true;
      _isSelectionMode = false;
      _selectedProgramNames.clear();
    });

    try {
      final kullanici = FirebaseAuth.instance.currentUser;
      if (kullanici != null) {
        final querySnapshot = await FirebaseFirestore.instance
            .collection('programlar')
            .where('kullaniciId', isEqualTo: kullanici.uid)
            .get();

        // 1. Group documents by their base names
        Map<String, Map<String, dynamic>> combinedMap = {};

        for (var doc in querySnapshot.docs) {
          final data = doc.data();
          data['id'] = doc.id;
          final String name = data['isim'] ?? '';

          if (name.endsWith(' - Fitness')) {
            final baseName = name.substring(0, name.length - ' - Fitness'.length);
            combinedMap.putIfAbsent(baseName, () => {})['fitness'] = data;
          } else if (name.endsWith(' - Beslenme')) {
            final baseName = name.substring(0, name.length - ' - Beslenme'.length);
            combinedMap.putIfAbsent(baseName, () => {})['beslenme'] = data;
          }
        }

        // 2. Only keep pairs that have BOTH fitness and beslenme
        final List<Map<String, dynamic>> list = [];
        combinedMap.forEach((baseName, map) {
          if (map.containsKey('fitness') && map.containsKey('beslenme')) {
            final fitnessData = map['fitness'];
            final beslenmeData = map['beslenme'];

            final Timestamp? tA = fitnessData['olusturmaTarihi'] as Timestamp?;
            final Timestamp? tB = beslenmeData['olusturmaTarihi'] as Timestamp?;
            final Timestamp latestTimestamp = (tA != null && tB != null)
                ? (tA.compareTo(tB) > 0 ? tA : tB)
                : (tA ?? tB ?? Timestamp.now());

            list.add({
              'isim': baseName,
              'fitness': fitnessData,
              'beslenme': beslenmeData,
              'olusturmaTarihi': latestTimestamp,
            });
          }
        });

        list.sort((a, b) {
          final tA = a['olusturmaTarihi'] as Timestamp;
          final tB = b['olusturmaTarihi'] as Timestamp;
          return tB.compareTo(tA);
        });

        setState(() {
          _combinedProgramlar = list;
        });
      }
    } catch (e) {
      debugPrint('Birleşik programlar getirilirken hata: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _toggleSelection(String baseName) {
    HapticFeedback.lightImpact();
    setState(() {
      if (_selectedProgramNames.contains(baseName)) {
        _selectedProgramNames.remove(baseName);
        if (_selectedProgramNames.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedProgramNames.add(baseName);
      }
    });
  }

  Future<void> _seciliProgramlariSil() async {
    HapticFeedback.mediumImpact();
    if (_selectedProgramNames.isEmpty) return;

    final messenger = ScaffoldMessenger.of(context);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: UygulamaRenkleri.yuzey,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Programları Sil',
          style: TextStyle(color: UygulamaRenkleri.hata, fontWeight: FontWeight.bold),
        ),
        content: Text('${_selectedProgramNames.length} adet seçili birleşik program (antrenman ve beslenme dahil) kalıcı olarak silinecektir. Onaylıyor musunuz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: UygulamaRenkleri.hata),
            child: const Text('Sil', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _isLoading = true;
      });

      try {
        final batch = FirebaseFirestore.instance.batch();
        for (var baseName in _selectedProgramNames) {
          final program = _combinedProgramlar.firstWhere((p) => p['isim'] == baseName);
          final fitnessId = program['fitness']['id'];
          final beslenmeId = program['beslenme']['id'];

          final fitDoc = FirebaseFirestore.instance.collection('programlar').doc(fitnessId);
          final besDoc = FirebaseFirestore.instance.collection('programlar').doc(beslenmeId);

          batch.delete(fitDoc);
          batch.delete(besDoc);
        }

        await batch.commit();

        messenger.showSnackBar(
          SnackBar(
            content: const Text('Seçili birleşik programlar başarıyla silindi.'),
            backgroundColor: UygulamaRenkleri.basari,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      } catch (e) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Silme işleminde hata oluştu: $e'),
            backgroundColor: UygulamaRenkleri.hata,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      } finally {
        _programlariGetir();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(_isSelectionMode ? '${_selectedProgramNames.length} Seçildi' : 'Birleşik Programlarım'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  setState(() {
                    _isSelectionMode = false;
                    _selectedProgramNames.clear();
                  });
                },
              )
            : null,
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
              _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: UygulamaRenkleri.ikincil,
                      ),
                    )
                  : _combinedProgramlar.isEmpty
                      ? _programYokArayuzu()
                      : _programlarArayuzu(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _programYokArayuzu() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: GlassKart(
          borderRadius: 32,
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: UygulamaRenkleri.ikincil.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                  border: Border.all(color: UygulamaRenkleri.ikincil.withValues(alpha: 0.15), width: 1.5),
                ),
                child: const Icon(
                  Icons.health_and_safety_rounded,
                  size: 64,
                  color: UygulamaRenkleri.ikincil,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Birleşik Planın Yok',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                'Hem antrenman hem de beslenme planını birleştirerek tek bir çatı altında takip et.',
                style: TextStyle(
                  fontSize: 14,
                  color: UygulamaRenkleri.metinIkincil,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      colors: [UygulamaRenkleri.ikincil, UygulamaRenkleri.birincil],
                    ),
                  ),
                  child: ElevatedButton(
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      final sonuc = await Navigator.push(
                        context,
                        SayfaGecisi.olustur(const FitnessProgramOlusturmaEkrani(
                          isCombined: true,
                        )),
                      );
                      if (sonuc == true) {
                        _programlariGetir();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Fitness ve Beslenme Programı Ekle',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _programlarArayuzu() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            itemCount: _combinedProgramlar.length,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemBuilder: (context, index) {
              final program = _combinedProgramlar[index];
              final String baseName = program['isim'] ?? 'Birleşik Program';
              final fitness = program['fitness'] ?? {};
              final beslenme = program['beslenme'] ?? {};

              final int calismaGunleri = fitness['calisilanGunSayisi'] ?? 3;
              final Map<String, dynamic> fitnessGunler = fitness['gunler'] ?? {};
              final Map<String, dynamic> beslenmeGunler = beslenme['gunler'] ?? {};

              final double hedefKalori = (beslenme['hedefKalori'] ?? 2000.0).toDouble();
              final double hedefProtein = (beslenme['hedefProtein'] ?? 150.0).toDouble();
              final double hedefKarbonhidrat = (beslenme['hedefKarbonhidrat'] ?? 200.0).toDouble();
              final double hedefYag = (beslenme['hedefYag'] ?? 60.0).toDouble();

              final secili = _selectedProgramNames.contains(baseName);

              return AnimasyonluListeElemani(
                index: index,
                child: GestureDetector(
                  onLongPress: () {
                    HapticFeedback.heavyImpact();
                    setState(() {
                      _isSelectionMode = true;
                      _selectedProgramNames.add(baseName);
                    });
                  },
                  onTap: () {
                    if (_isSelectionMode) {
                      _toggleSelection(baseName);
                    }
                  },
                  child: GlassKart(
                    borderRadius: 24,
                    margin: const EdgeInsets.only(bottom: 14),
                    borderColor: secili
                        ? UygulamaRenkleri.ikincil
                        : UygulamaRenkleri.glassKenarlik,
                    backgroundGradients: secili
                        ? [
                            UygulamaRenkleri.ikincil.withValues(alpha: 0.08),
                            UygulamaRenkleri.ikincil.withValues(alpha: 0.02),
                          ]
                        : null,
                    padding: const EdgeInsets.all(4.0),
                    child: Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        leading: _isSelectionMode
                            ? Checkbox(
                                value: secili,
                                activeColor: UygulamaRenkleri.ikincil,
                                checkColor: Colors.white,
                                onChanged: (val) => _toggleSelection(baseName),
                              )
                            : Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: UygulamaRenkleri.ikincil.withValues(alpha: 0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.health_and_safety_rounded,
                                  color: UygulamaRenkleri.ikincil,
                                  size: 20,
                                ),
                              ),
                        title: Text(
                          baseName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Text(
                          '$calismaGunleri Gün Antrenman | ${hedefKalori.toInt()} kcal Beslenme',
                          style: const TextStyle(
                            color: UygulamaRenkleri.metinIkincil,
                            fontSize: 12,
                          ),
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12.0),
                            child: Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
                          ),
                          const SizedBox(height: 12),
                          
                          // 1. ANTRENMAN KISMI
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                            child: Row(
                              children: [
                                Icon(Icons.fitness_center_rounded, color: UygulamaRenkleri.birincil, size: 16),
                                SizedBox(width: 8),
                                Text(
                                  'Antrenman Programı',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: UygulamaRenkleri.birincil, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          ...List.generate(calismaGunleri, (gunIdx) {
                            final gunNo = gunIdx + 1;
                            final gunData = fitnessGunler[gunNo.toString()] ?? {};
                            final List<dynamic> egzersizler = gunData['egzersizler'] ?? [];

                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: ExpansionTile(
                                leading: const Icon(Icons.calendar_today_rounded, color: UygulamaRenkleri.birincil, size: 14),
                                title: Text(
                                  '$gunNo. Gün Antrenmanı',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white70),
                                ),
                                subtitle: Text(
                                  '${egzersizler.length} Hareket',
                                  style: const TextStyle(fontSize: 11, color: UygulamaRenkleri.metinIkincil),
                                ),
                                children: [
                                  if (egzersizler.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.all(12.0),
                                      child: Text(
                                        'Bu gün için seçilmiş hareket yok.',
                                        style: TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 12),
                                      ),
                                    )
                                  else
                                    ListView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: egzersizler.length,
                                      itemBuilder: (context, i) {
                                        final egzersizIsmi = egzersizler[i]['isim'] ?? 'Bilinmeyen Hareket';
                                        return ListTile(
                                          dense: true,
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                                          leading: const Icon(Icons.arrow_forward_ios_rounded, color: UygulamaRenkleri.birincil, size: 10),
                                          title: Text(
                                            egzersizIsmi,
                                            style: const TextStyle(color: Colors.white, fontSize: 13),
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                            );
                          }),
                          
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12.0),
                            child: Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
                          ),
                          const SizedBox(height: 12),
                          
                          // 2. BESLENME KISMI
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                            child: Row(
                              children: [
                                Icon(Icons.restaurant_rounded, color: UygulamaRenkleri.vurgu, size: 16),
                                SizedBox(width: 8),
                                Text(
                                  'Beslenme Programı (Günlük Makrolar)',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: UygulamaRenkleri.vurgu, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _makroKutusu('Kalori', '${hedefKalori.toInt()}', 'kcal', UygulamaRenkleri.vurgu),
                                _makroKutusu('Protein', '${hedefProtein.toInt()}', 'g', UygulamaRenkleri.birincil),
                                _makroKutusu('Karb.', '${hedefKarbonhidrat.toInt()}', 'g', Colors.amberAccent),
                                _makroKutusu('Yağ', '${hedefYag.toInt()}', 'g', UygulamaRenkleri.ikincil),
                              ],
                            ),
                          ),
                          ...List.generate(beslenmeGunler.length, (gunIdx) {
                            final gunNo = gunIdx + 1;
                            final gunData = beslenmeGunler[gunNo.toString()] ?? {};
                            final List<dynamic> besinler = gunData['besinler'] ?? [];

                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: ExpansionTile(
                                leading: const Icon(Icons.restaurant_menu_rounded, color: UygulamaRenkleri.vurgu, size: 14),
                                title: Text(
                                  '$gunNo. Gün Beslenmesi',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white70),
                                ),
                                subtitle: Text(
                                  '${besinler.length} Besin',
                                  style: const TextStyle(fontSize: 11, color: UygulamaRenkleri.metinIkincil),
                                ),
                                children: [
                                  if (besinler.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.all(12.0),
                                      child: Text(
                                        'Bu gün için seçilmiş besin yok.',
                                        style: TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 12),
                                      ),
                                    )
                                  else
                                    ListView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: besinler.length,
                                      itemBuilder: (context, i) {
                                        final besinIsmi = besinler[i]['isim'] ?? 'Bilinmeyen Besin';
                                        final miktar = besinler[i]['miktar'] ?? 100.0;
                                        final cal = besinler[i]['kalori'] ?? 0.0;
                                        final prot = besinler[i]['protein'] ?? 0.0;
                                        final carb = besinler[i]['karbonhidrat'] ?? 0.0;
                                        final yag = besinler[i]['yag'] ?? 0.0;

                                        return ListTile(
                                          dense: true,
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                                          leading: const Icon(Icons.arrow_forward_ios_rounded, color: UygulamaRenkleri.vurgu, size: 10),
                                          title: Text(
                                            '$besinIsmi (${miktar.toInt()}g)',
                                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                                          ),
                                          subtitle: Text(
                                            '${cal.toInt()} kcal | P: ${prot}g | K: ${carb}g | Y: ${yag}g',
                                            style: const TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 11),
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                            );
                          }),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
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
            child: _isSelectionMode
                ? ElevatedButton.icon(
                    onPressed: _seciliProgramlariSil,
                    icon: const Icon(Icons.delete_rounded, color: Colors.white, size: 20),
                    label: Text(
                      'Seçili Programları Sil (${_selectedProgramNames.length})',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: UygulamaRenkleri.hata,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  )
                : Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [UygulamaRenkleri.ikincil, UygulamaRenkleri.birincil],
                      ),
                    ),
                    child: ElevatedButton(
                      onPressed: () async {
                        HapticFeedback.lightImpact();
                        final sonuc = await Navigator.push(
                          context,
                          SayfaGecisi.olustur(const FitnessProgramOlusturmaEkrani(
                            isCombined: true,
                          )),
                        );
                        if (sonuc == true) {
                          _programlariGetir();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Yeni Fitness & Beslenme Programı Ekle',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _makroKutusu(String baslik, String deger, String birim, Color renk) {
    return Column(
      children: [
        Text(
          deger,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: renk,
          ),
        ),
        Text(
          '$birim $baslik',
          style: const TextStyle(
            fontSize: 10,
            color: UygulamaRenkleri.metinIkincil,
          ),
        ),
      ],
    );
  }
}
