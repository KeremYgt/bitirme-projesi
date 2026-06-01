import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../../modeller/besin_modeli.dart';

class BeslenmeEkran extends StatefulWidget {
  const BeslenmeEkran({super.key});

  @override
  State<BeslenmeEkran> createState() => _BeslenmeEkranState();
}

class _BeslenmeEkranState extends State<BeslenmeEkran> {
  List<Besin> _tumBesinler = [];
  List<Besin> _filtrelenmisBesinler = [];
  Besin? _secilenBesin;
  double _girilenGram = 100.0;

  final TextEditingController _aramaDenetleyici = TextEditingController();
  final TextEditingController _gramDenetleyici = TextEditingController(
    text: '100',
  );

  String _seciliKategori = 'Tümü';
  bool _veritabaniYukleniyor = true;
  String? _hataMesaji;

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
    _gramDenetleyici.addListener(_gramGuncelle);
  }

  @override
  void dispose() {
    _aramaDenetleyici.dispose();
    _gramDenetleyici.dispose();
    super.dispose();
  }

  Future<void> _besinleriYukle() async {
    setState(() {
      _veritabaniYukleniyor = true;
      _hataMesaji = null;
    });

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('besinler')
          .get();
      final besinler = snapshot.docs
          .map((doc) => Besin.fromFirestore(doc))
          .toList();

      // Türkçe karakterlere duyarlı alfabetik sıralama
      besinler.sort(
        (a, b) => a.isim.toLowerCase().compareTo(b.isim.toLowerCase()),
      );

      setState(() {
        _tumBesinler = besinler;
        _filtrelenmisBesinler = List.from(besinler);
        if (_tumBesinler.isNotEmpty) {
          // Varsayılan olarak listedeki ilk besini seçelim
          _secilenBesin = _tumBesinler.first;
        }
        _veritabaniYukleniyor = false;
      });
    } catch (e) {
      setState(() {
        _hataMesaji = 'Besinler yüklenirken bir hata oluştu: $e';
        _veritabaniYukleniyor = false;
      });
    }
  }

  void _aramaYap() {
    final aramaMetni = _aramaDenetleyici.text.toLowerCase();
    setState(() {
      _filtrelenmisBesinler = _tumBesinler.where((besin) {
        final isimUyar = besin.isim.toLowerCase().contains(aramaMetni);
        final kategoriUyar =
            _seciliKategori == 'Tümü' || besin.kategori == _seciliKategori;
        return isimUyar && kategoriUyar;
      }).toList();
    });
  }

  void _gramGuncelle() {
    final metin = _gramDenetleyici.text;
    if (metin.isEmpty) {
      setState(() {
        _girilenGram = 0.0;
      });
      return;
    }

    final deger = double.tryParse(metin);
    if (deger != null) {
      setState(() {
        _girilenGram = deger;
      });
    }
  }

  void _kategoriDegistir(String yeniKategori) {
    setState(() {
      _seciliKategori = yeniKategori;
      _aramaYap();
    });
  }

  void _besinSec(Besin besin) {
    setState(() {
      _secilenBesin = besin;
    });
    // Klavye odağını kaybetmek için
    FocusScope.of(context).unfocus();
  }

  void _presetUygula(double gram) {
    _gramDenetleyici.text = gram.toInt().toString();
    setState(() {
      _girilenGram = gram;
    });
  }

  @override
  Widget build(BuildContext context) {
    Map<String, double> hesaplananDegerler = {
      'kalori': 0.0,
      'protein': 0.0,
      'karbonhidrat': 0.0,
      'yag': 0.0,
    };

    if (_secilenBesin != null) {
      hesaplananDegerler = _secilenBesin!.degerleriHesapla(_girilenGram);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Besin Değerleri ve Gramaj'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: UygulamaRenkleri.birincil),
            tooltip: 'Yenile',
            onPressed: _veritabaniYukleniyor ? null : _besinleriYukle,
          ),
        ],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Column(
          children: [
            // ÜST KISIM: Hesaplayıcı ve Makrolar
            if (_secilenBesin != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: UygulamaRenkleri.yuzey,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: UygulamaRenkleri.birincil.withValues(alpha: 0.2),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Seçilen Besin Başlığı
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _secilenBesin!.isim,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _secilenBesin!.kategori,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: UygulamaRenkleri.metinIkincil,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: UygulamaRenkleri.birincil.withValues(
                              alpha: 0.1,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'ÇİĞ / RAW',
                            style: TextStyle(
                              color: UygulamaRenkleri.birincil,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(
                      color: Colors.grey,
                      height: 24,
                      thickness: 0.5,
                    ),

                    // Gramaj Girişi ve Presets
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _gramDenetleyici,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Gramaj',
                              hintText: '100',

                              prefixIcon: const Icon(
                                Icons.scale,
                                color: UygulamaRenkleri.metinIkincil,
                              ),
                              filled: true,
                              fillColor: UygulamaRenkleri.arkaPlan,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: _presetButonu(50)),
                                  const SizedBox(width: 6),
                                  Expanded(child: _presetButonu(100)),
                                  const SizedBox(width: 6),
                                  Expanded(child: _presetButonu(150)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(child: _presetButonu(200)),
                                  const SizedBox(width: 6),
                                  Expanded(child: _presetButonu(250)),
                                  const SizedBox(width: 6),
                                  Expanded(child: _presetButonu(500)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Makro ve Kalori Kartları (4 Sütunlu)
                    Row(
                      children: [
                        Expanded(
                          child: _makroGosterge(
                            baslik: 'Kalori',
                            deger: '${hesaplananDegerler['kalori']}',
                            birim: 'kcal',
                            renk: UygulamaRenkleri.vurgu,
                            ikon: Icons.local_fire_department,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _makroGosterge(
                            baslik: 'Protein',
                            deger: '${hesaplananDegerler['protein']}',
                            birim: 'g',
                            renk: UygulamaRenkleri.birincil,
                            ikon: Icons.fitness_center,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _makroGosterge(
                            baslik: 'Karb.',
                            deger: '${hesaplananDegerler['karbonhidrat']}',
                            birim: 'g',
                            renk: Colors.amberAccent,
                            ikon: Icons.grain,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _makroGosterge(
                            baslik: 'Yağ',
                            deger: '${hesaplananDegerler['yag']}',
                            birim: 'g',
                            renk: UygulamaRenkleri.ikincil,
                            ikon: Icons.opacity,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            // ARAMA BAR BARBARI
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 4.0,
              ),
              child: TextField(
                controller: _aramaDenetleyici,
                decoration: InputDecoration(
                  hintText: 'Besinlerde ara... (örn. Tavuk, Yulaf, Muz)',
                  prefixIcon: const Icon(
                    Icons.search,
                    color: UygulamaRenkleri.metinIkincil,
                  ),
                  suffixIcon: _aramaDenetleyici.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear,
                            color: UygulamaRenkleri.metinIkincil,
                          ),
                          onPressed: () => _aramaDenetleyici.clear(),
                        )
                      : null,
                  filled: true,
                  fillColor: UygulamaRenkleri.yuzey,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),

            // KATEGORİ CHIP'LERİ
            SizedBox(
              height: 52,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: _kategoriler.length,
                itemBuilder: (context, index) {
                  final kat = _kategoriler[index];
                  final seciliMi = _seciliKategori == kat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(kat),
                      selected: seciliMi,
                      selectedColor: UygulamaRenkleri.birincil,
                      backgroundColor: UygulamaRenkleri.yuzey,
                      labelStyle: TextStyle(
                        color: seciliMi ? Colors.black : Colors.white,
                        fontWeight: seciliMi
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 13,
                      ),
                      onSelected: (secildi) {
                        if (secildi) {
                          _kategoriDegistir(kat);
                        }
                      },
                    ),
                  );
                },
              ),
            ),

            // BESİN LİSTESİ
            Expanded(
              child: _veritabaniYukleniyor
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: UygulamaRenkleri.birincil,
                      ),
                    )
                  : _hataMesaji != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 64,
                              color: UygulamaRenkleri.hata,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _hataMesaji!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _besinleriYukle,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: UygulamaRenkleri.birincil,
                              ),
                              child: const Text(
                                'Yeniden Dene',
                                style: TextStyle(color: Colors.black),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _filtrelenmisBesinler.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_off,
                            size: 64,
                            color: UygulamaRenkleri.metinIkincil.withValues(
                              alpha: 0.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Aradığınız kriterlere uygun besin bulunamadı.',
                            style: TextStyle(
                              color: UygulamaRenkleri.metinIkincil,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _filtrelenmisBesinler.length,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      itemBuilder: (context, index) {
                        final besin = _filtrelenmisBesinler[index];
                        final secildiMi = _secilenBesin?.id == besin.id;

                        return Card(
                          color: secildiMi
                              ? UygulamaRenkleri.birincil.withValues(alpha: 0.1)
                              : UygulamaRenkleri.yuzey,
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: secildiMi
                                  ? UygulamaRenkleri.birincil
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            onTap: () => _besinSec(besin),
                            title: Text(
                              besin.isim,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: secildiMi
                                    ? UygulamaRenkleri.birincil
                                    : Colors.white,
                              ),
                            ),
                            subtitle: Text(
                              '100g için: ${besin.kalori.toInt()} kcal | P: ${besin.protein}g | K: ${besin.karbonhidrat}g | Y: ${besin.yag}g',
                              style: const TextStyle(
                                fontSize: 12,
                                color: UygulamaRenkleri.metinIkincil,
                              ),
                            ),
                            trailing: secildiMi
                                ? const Icon(
                                    Icons.check_circle,
                                    color: UygulamaRenkleri.birincil,
                                  )
                                : const Icon(
                                    Icons.arrow_forward_ios,
                                    size: 14,
                                    color: UygulamaRenkleri.metinIkincil,
                                  ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _presetButonu(double gram) {
    return SizedBox(
      height: 32,
      child: ElevatedButton(
        onPressed: () => _presetUygula(gram),
        style: ElevatedButton.styleFrom(
          backgroundColor: UygulamaRenkleri.yuzey,
          foregroundColor: Colors.white,
          padding: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.1),
              width: 1,
            ),
          ),
          textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
        child: Text('${gram.toInt()}g'),
      ),
    );
  }

  Widget _makroGosterge({
    required String baslik,
    required String deger,
    required String birim,
    required Color renk,
    required IconData ikon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: UygulamaRenkleri.arkaPlan,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: renk.withValues(alpha: 0.15), width: 1),
      ),
      child: Column(
        children: [
          Icon(ikon, color: renk, size: 20),
          const SizedBox(height: 6),
          Text(
            deger,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            birim,
            style: TextStyle(
              fontSize: 10,
              color: renk,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            baslik,
            style: const TextStyle(
              fontSize: 10,
              color: UygulamaRenkleri.metinIkincil,
            ),
          ),
        ],
      ),
    );
  }
}
