import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../../cekirdek/tema/glass_kart.dart';
import '../../../cekirdek/tema/animasyonlu_liste_elemani.dart';
import '../../../cekirdek/tema/sayfa_gecisleri.dart';
import 'beslenme_program_olusturma_ekrani.dart';

class BeslenmeAnaEkrani extends StatefulWidget {
  const BeslenmeAnaEkrani({super.key});

  @override
  State<BeslenmeAnaEkrani> createState() => _BeslenmeAnaEkraniState();
}

class _BeslenmeAnaEkraniState extends State<BeslenmeAnaEkrani> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _programlar = [];

  // Multi-Selection State
  bool _isSelectionMode = false;
  final Set<String> _selectedProgramIds = {};

  @override
  void initState() {
    super.initState();
    _programlariGetir();
  }

  Future<void> _programlariGetir() async {
    setState(() {
      _isLoading = true;
      _isSelectionMode = false;
      _selectedProgramIds.clear();
    });

    try {
      final kullanici = FirebaseAuth.instance.currentUser;
      if (kullanici != null) {
        final querySnapshot = await FirebaseFirestore.instance
            .collection('programlar')
            .where('kullaniciId', isEqualTo: kullanici.uid)
            .where('tip', isEqualTo: 'beslenme')
            .get();

        final list = querySnapshot.docs
            .map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              return data;
            })
            .where((data) =>
                data['isCombined'] != true &&
                !(data['isim']?.toString().endsWith(' - Beslenme') ?? false))
            .toList();

        list.sort((a, b) {
          final tA = a['olusturmaTarihi'] as Timestamp?;
          final tB = b['olusturmaTarihi'] as Timestamp?;
          if (tA == null || tB == null) return 0;
          return tB.compareTo(tA);
        });

        setState(() {
          _programlar = list;
        });
      }
    } catch (e) {
      debugPrint('Beslenme programları getirilirken hata: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _toggleSelection(String id) {
    HapticFeedback.lightImpact();
    setState(() {
      if (_selectedProgramIds.contains(id)) {
        _selectedProgramIds.remove(id);
        if (_selectedProgramIds.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedProgramIds.add(id);
      }
    });
  }

  Future<void> _seciliProgramlariSil() async {
    HapticFeedback.mediumImpact();
    if (_selectedProgramIds.isEmpty) return;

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
        content: Text('${_selectedProgramIds.length} adet seçili beslenme programı kalıcı olarak silinecektir. Onaylıyor musunuz?'),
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
        for (var id in _selectedProgramIds) {
          final docRef = FirebaseFirestore.instance.collection('programlar').doc(id);
          batch.delete(docRef);
        }
        await batch.commit();

        messenger.showSnackBar(
          SnackBar(
            content: const Text('Seçili programlar başarıyla silindi.'),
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
        title: Text(_isSelectionMode ? '${_selectedProgramIds.length} Seçildi' : 'Beslenme Programlarım'),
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
                    _selectedProgramIds.clear();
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
                        color: UygulamaRenkleri.vurgu,
                      ),
                    )
                  : _programlar.isEmpty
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
                  color: UygulamaRenkleri.vurgu.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                  border: Border.all(color: UygulamaRenkleri.vurgu.withValues(alpha: 0.15), width: 1.5),
                ),
                child: const Icon(
                  Icons.restaurant_rounded,
                  size: 64,
                  color: UygulamaRenkleri.vurgu,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Beslenme Programın Yok',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                'Gemini yapay zekası ile ideal kalori ve makro hedeflerine en uygun beslenme programlarını hemen planla.',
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
                      colors: [UygulamaRenkleri.vurgu, UygulamaRenkleri.birincil],
                    ),
                  ),
                  child: ElevatedButton(
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      final sonuc = await Navigator.push(
                        context,
                        SayfaGecisi.olustur(const BeslenmeProgramOlusturmaEkrani(
                          isCombined: false,
                        )),
                      );
                      if (sonuc == true) {
                        _programlariGetir();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Beslenme Programı Ekle',
                      style: TextStyle(
                        fontSize: 16,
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
            itemCount: _programlar.length,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemBuilder: (context, index) {
              final program = _programlar[index];
              final String id = program['id'] ?? '';
              final String programIsmi = program['isim'] ?? 'Beslenme Programı';
              final String hedef = program['hedef'] ?? 'Kilo Koruma';
              final double hedefKalori = (program['hedefKalori'] ?? 2000.0).toDouble();
              final double hedefProtein = (program['hedefProtein'] ?? 150.0).toDouble();
              final double hedefKarbonhidrat = (program['hedefKarbonhidrat'] ?? 200.0).toDouble();
              final double hedefYag = (program['hedefYag'] ?? 60.0).toDouble();
              final Map<String, dynamic> gunler = program['gunler'] ?? {};
              final secili = _selectedProgramIds.contains(id);

              return AnimasyonluListeElemani(
                index: index,
                child: GestureDetector(
                  onLongPress: () {
                    HapticFeedback.heavyImpact();
                    setState(() {
                      _isSelectionMode = true;
                      _selectedProgramIds.add(id);
                    });
                  },
                  onTap: () {
                    if (_isSelectionMode) {
                      _toggleSelection(id);
                    }
                  },
                  child: GlassKart(
                    borderRadius: 24,
                    margin: const EdgeInsets.only(bottom: 14),
                    borderColor: secili
                        ? UygulamaRenkleri.vurgu
                        : UygulamaRenkleri.glassKenarlik,
                    backgroundGradients: secili
                        ? [
                            UygulamaRenkleri.vurgu.withValues(alpha: 0.08),
                            UygulamaRenkleri.vurgu.withValues(alpha: 0.02),
                          ]
                        : null,
                    padding: const EdgeInsets.all(4.0),
                    child: Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        leading: _isSelectionMode
                            ? Checkbox(
                                value: secili,
                                activeColor: UygulamaRenkleri.vurgu,
                                checkColor: Colors.black,
                                onChanged: (val) => _toggleSelection(id),
                              )
                            : Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: UygulamaRenkleri.vurgu.withValues(alpha: 0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.restaurant_rounded,
                                  color: UygulamaRenkleri.vurgu,
                                  size: 20,
                                ),
                              ),
                        title: Text(
                          programIsmi,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Text(
                          hedef,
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
                          // Makro Kutuları
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12.0),
                            child: Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
                          ),
                          const SizedBox(height: 8),
                          // Günler listesi
                          ...List.generate(gunler.length, (gunIdx) {
                            final gunNo = gunIdx + 1;
                            final gunData = gunler[gunNo.toString()] ?? {};
                            final List<dynamic> besinler = gunData['besinler'] ?? [];

                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.03)),
                              ),
                              child: ExpansionTile(
                                leading: const Icon(Icons.restaurant_menu_rounded, color: UygulamaRenkleri.vurgu, size: 16),
                                title: Text(
                                  '$gunNo. Gün Beslenmesi',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                                subtitle: Text(
                                  '${besinler.length} Besin',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: UygulamaRenkleri.metinIkincil,
                                  ),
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
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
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
                      'Seçili Programları Sil (${_selectedProgramIds.length})',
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
                        colors: [UygulamaRenkleri.vurgu, UygulamaRenkleri.birincil],
                      ),
                    ),
                    child: ElevatedButton(
                      onPressed: () async {
                        HapticFeedback.lightImpact();
                        final sonuc = await Navigator.push(
                          context,
                          SayfaGecisi.olustur(const BeslenmeProgramOlusturmaEkrani(
                            isCombined: false,
                          )),
                        );
                        if (sonuc == true) {
                          _programlariGetir();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Yeni Beslenme Programı Ekle',
                        style: TextStyle(
                          fontSize: 16,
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
