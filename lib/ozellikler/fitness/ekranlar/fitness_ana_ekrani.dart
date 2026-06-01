import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../../cekirdek/tema/glass_kart.dart';
import '../../../cekirdek/tema/animasyonlu_liste_elemani.dart';
import '../../../cekirdek/tema/sayfa_gecisleri.dart';
import 'fitness_program_olusturma_ekrani.dart';

class FitnessAnaEkrani extends StatefulWidget {
  const FitnessAnaEkrani({super.key});

  @override
  State<FitnessAnaEkrani> createState() => _FitnessAnaEkraniState();
}

class _FitnessAnaEkraniState extends State<FitnessAnaEkrani> {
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
            .where('tip', isEqualTo: 'fitness')
            .get();

        final list = querySnapshot.docs
            .map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              return data;
            })
            .where((data) =>
                data['isCombined'] != true &&
                !(data['isim']?.toString().endsWith(' - Fitness') ?? false))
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
      debugPrint('Fitness programları getirilirken hata: $e');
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
        content: Text('${_selectedProgramIds.length} adet seçili fitness programı kalıcı olarak silinecektir. Onaylıyor musunuz?'),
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
        title: Text(_isSelectionMode ? '${_selectedProgramIds.length} Seçildi' : 'Fitness Programlarım'),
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
                        color: UygulamaRenkleri.birincil,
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
                  color: UygulamaRenkleri.birincil.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                  border: Border.all(color: UygulamaRenkleri.birincil.withValues(alpha: 0.15), width: 1.5),
                ),
                child: const Icon(
                  Icons.fitness_center_rounded,
                  size: 64,
                  color: UygulamaRenkleri.birincil,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Antrenman Programın Yok',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                'Kendine özel antrenman günlerini belirle ve yapay zeka desteğiyle hareketlerini hemen oluştur.',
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
                      colors: [UygulamaRenkleri.birincil, UygulamaRenkleri.vurgu],
                    ),
                  ),
                  child: ElevatedButton(
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      final sonuc = await Navigator.push(
                        context,
                        SayfaGecisi.olustur(const FitnessProgramOlusturmaEkrani(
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
                      'Fitness Programı Ekle',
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
              final String programIsmi = program['isim'] ?? 'Fitness Programı';
              final int calismaGunleri = program['calisilanGunSayisi'] ?? 3;
              final int dinlenmeGunleri = program['dinlenilenGunSayisi'] ?? 4;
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
                        ? UygulamaRenkleri.birincil
                        : UygulamaRenkleri.glassKenarlik,
                    backgroundGradients: secili
                        ? [
                            UygulamaRenkleri.birincil.withValues(alpha: 0.08),
                            UygulamaRenkleri.birincil.withValues(alpha: 0.02),
                          ]
                        : null,
                    padding: const EdgeInsets.all(4.0),
                    child: Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        leading: _isSelectionMode
                            ? Checkbox(
                                value: secili,
                                activeColor: UygulamaRenkleri.birincil,
                                checkColor: Colors.black,
                                onChanged: (val) => _toggleSelection(id),
                              )
                            : Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: UygulamaRenkleri.birincil.withValues(alpha: 0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.fitness_center_rounded,
                                  color: UygulamaRenkleri.birincil,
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
                          '$calismaGunleri Gün Çalışma / $dinlenmeGunleri Gün Dinlenme',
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
                          const SizedBox(height: 8),
                          ...List.generate(calismaGunleri, (gunIdx) {
                            final gunNo = gunIdx + 1;
                            final gunData = gunler[gunNo.toString()] ?? {};
                            final List<dynamic> egzersizler = gunData['egzersizler'] ?? [];

                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.03)),
                              ),
                              child: ExpansionTile(
                                leading: const Icon(Icons.calendar_today_rounded, color: UygulamaRenkleri.birincil, size: 16),
                                title: Text(
                                  '$gunNo. Gün Antrenmanı',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                                subtitle: Text(
                                  '${egzersizler.length} Hareket',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: UygulamaRenkleri.metinIkincil,
                                  ),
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
                        colors: [UygulamaRenkleri.birincil, UygulamaRenkleri.vurgu],
                      ),
                    ),
                    child: ElevatedButton(
                      onPressed: () async {
                        HapticFeedback.lightImpact();
                        final sonuc = await Navigator.push(
                          context,
                          SayfaGecisi.olustur(const FitnessProgramOlusturmaEkrani(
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
                        'Yeni Fitness Programı Ekle',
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
}
