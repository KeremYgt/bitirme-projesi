import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../saglayicilar/antrenman_saglayici.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../../cekirdek/database_seeder.dart';
import '../widgetlar/insan_vucudu_widget.dart';
import '../../../modeller/egzersiz_modeli.dart';
import 'egzersiz_detay_ekrani.dart';

class AntrenmanProgramiEkrani extends StatefulWidget {
  final String hedef;
  final int antrenmanGunleri;

  const AntrenmanProgramiEkrani({
    super.key,
    required this.hedef,
    required this.antrenmanGunleri,
  });

  @override
  State<AntrenmanProgramiEkrani> createState() => _AntrenmanProgramiEkraniState();
}

class _AntrenmanProgramiEkraniState extends State<AntrenmanProgramiEkrani> {
  Egzersiz? _sonTiklananEgzersiz;
  final Set<String> _secilenHareketIdleri = {};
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AntrenmanSaglayici>().egzersizleriGetir();
    });
  }

  void _programiKaydet() {
    // Şimdilik sadece başarılı mesajı gösteriyoruz, ileride Firebase'e kaydedilebilir
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Program başarıyla kaydedildi!'),
        backgroundColor: UygulamaRenkleri.birincil,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Program Hazırlama'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
        IconButton(
          icon: const Icon(Icons.add_to_drive, color: UygulamaRenkleri.vurgu),
          tooltip: 'Veritabanını Doldur (Geçici)',
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            final saglayici = Provider.of<AntrenmanSaglayici>(context, listen: false);
            final basarili = await DatabaseSeeder.egzersizleriDoldur();
            if (basarili) {
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('Veritabanı başarıyla dolduruldu!'),
                  backgroundColor: UygulamaRenkleri.basari,
                ),
              );
              saglayici.egzersizleriGetir();
            } else {
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('Hata: Veritabanı doldurulamadı. Lütfen Firestore erişim kurallarını kontrol edin.'),
                  backgroundColor: UygulamaRenkleri.hata,
                ),
              );
            }
          },
        ),
        ],
      ),
      floatingActionButton: _secilenHareketIdleri.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _programiKaydet,
              backgroundColor: UygulamaRenkleri.birincil,
              icon: const Icon(Icons.save, color: Colors.black),
              label: Text(
                'Programı Kaydet (${_secilenHareketIdleri.length})',
                style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
              ),
            )
          : null,
      body: Consumer<AntrenmanSaglayici>(
        builder: (context, saglayici, child) {
          if (saglayici.yukleniyor) {
            return const Center(child: CircularProgressIndicator(color: UygulamaRenkleri.birincil));
          }

          if (saglayici.hata != null) {
            return Center(child: Text(saglayici.hata!, style: const TextStyle(color: UygulamaRenkleri.hata)));
          }

          // Kategoriye göre filtreleme
          final filtrelenmisEgzersizler = saglayici.egzersizler.where((egzersiz) {
            if (_seciliKategori == 'Tümü') return true;
            // "Göğüs" seçildiğinde "Üst Göğüs" ve "Alt Göğüs" olanları da getirsin
            if (_seciliKategori == 'Göğüs') {
              return egzersiz.kasEtkisi.keys.any((k) => k.contains('Göğüs'));
            }
            return egzersiz.kasEtkisi.containsKey(_seciliKategori);
          }).toList();

          return Column(
            children: [
              // Üst Kısım: İnsan Modeli (Kas Haritası)
              Container(
                height: MediaQuery.of(context).size.height * 0.32,
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: UygulamaRenkleri.yuzey,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: UygulamaRenkleri.birincil.withValues(alpha: 0.3), width: 1),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _sonTiklananEgzersiz?.isim ?? 'Hareket Seçiniz',
                            style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 18),
                          ),
                          const SizedBox(height: 8),
                          if (_sonTiklananEgzersiz != null) ...[
                            const Text('Etkilenen Kaslar:', style: TextStyle(color: UygulamaRenkleri.metinIkincil)),
                            const SizedBox(height: 4),
                            ..._sonTiklananEgzersiz!.kasEtkisi.entries.map((e) => Text(
                                  '- ${e.key}: %${(e.value * 100).toInt()}',
                                  style: TextStyle(
                                    color: e.value >= 0.8 ? Colors.red : (e.value >= 0.5 ? Colors.orange : Colors.yellow),
                                    fontWeight: FontWeight.bold,
                                  ),
                                )),
                          ] else
                            const Text('Hareketlere dokunarak vücuttaki etkisini 3D olarak görebilirsiniz.',
                                style: TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 12)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: Center(
                        child: InsanVucuduWidget(
                          kasEtkisi: _sonTiklananEgzersiz?.kasEtkisi ?? {},
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Kas Grupları (Kategoriler)
              Container(
                height: 50,
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _kategoriler.length,
                  itemBuilder: (context, index) {
                    final kategori = _kategoriler[index];
                    final seciliMi = _seciliKategori == kategori;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ChoiceChip(
                        label: Text(kategori),
                        selected: seciliMi,
                        selectedColor: UygulamaRenkleri.birincil,
                        backgroundColor: UygulamaRenkleri.yuzey,
                        labelStyle: TextStyle(
                          color: seciliMi ? Colors.black : Colors.white,
                          fontWeight: seciliMi ? FontWeight.bold : FontWeight.normal,
                        ),
                        onSelected: (secildi) {
                          if (secildi) {
                            setState(() {
                              _seciliKategori = kategori;
                            });
                          }
                        },
                      ),
                    );
                  },
                ),
              ),

              // Alt Kısım: Egzersiz Listesi
              Expanded(
                child: ListView.builder(
                  itemCount: filtrelenmisEgzersizler.length,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemBuilder: (context, indeks) {
                    final egzersiz = filtrelenmisEgzersizler[indeks];
                    final seciliMi = _secilenHareketIdleri.contains(egzersiz.id);

                    return Card(
                      color: seciliMi ? UygulamaRenkleri.birincil.withValues(alpha: 0.1) : UygulamaRenkleri.yuzey,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: seciliMi ? UygulamaRenkleri.birincil : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        title: Text(
                          egzersiz.isim,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: seciliMi ? UygulamaRenkleri.birincil : Colors.white,
                          ),
                        ),
                        subtitle: Text(
                          egzersiz.aciklama,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 12),
                        ),
                        leading: Checkbox(
                          value: seciliMi,
                          activeColor: UygulamaRenkleri.birincil,
                          checkColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          onChanged: (deger) {
                            setState(() {
                              if (deger == true) {
                                _secilenHareketIdleri.add(egzersiz.id);
                              } else {
                                _secilenHareketIdleri.remove(egzersiz.id);
                              }
                              _sonTiklananEgzersiz = egzersiz;
                            });
                          },
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.info_outline, color: UygulamaRenkleri.vurgu),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => EgzersizDetayEkrani(egzersiz: egzersiz),
                              ),
                            );
                          },
                        ),
                        onTap: () {
                          setState(() {
                            if (_secilenHareketIdleri.contains(egzersiz.id)) {
                              _secilenHareketIdleri.remove(egzersiz.id);
                            } else {
                              _secilenHareketIdleri.add(egzersiz.id);
                            }
                            _sonTiklananEgzersiz = egzersiz;
                          });
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
