import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../../cekirdek/tema/glass_kart.dart';
import '../../../cekirdek/tema/sayfa_gecisleri.dart';
import '../saglayicilar/auth_servisi.dart';
import 'giris_ekrani.dart';

class KayitEkrani extends StatefulWidget {
  const KayitEkrani({super.key});

  @override
  State<KayitEkrani> createState() => _KayitEkraniState();
}

class _KayitEkraniState extends State<KayitEkrani> {
  final _formKey = GlobalKey<FormState>();

  final _adKontrolcusu = TextEditingController();
  final _soyadKontrolcusu = TextEditingController();
  final _yasKontrolcusu = TextEditingController();
  final _epostaKontrolcusu = TextEditingController();
  final _sifreKontrolcusu = TextEditingController();
  final _boyKontrolcusu = TextEditingController();
  final _kiloKontrolcusu = TextEditingController();

  String _secilenCinsiyet = 'Erkek';
  String _secilenHareket = 'Orta Düzey (Düzenli Antrenman)';
  bool _yukleniyor = false;

  final List<String> _cinsiyetSecenekleri = ['Erkek', 'Kadın', 'Diğer'];
  final List<String> _hareketSecenekleri = [
    'Hareketsiz (Masa Başı)',
    'Az Hareketli (Hafif Egzersiz)',
    'Orta Düzey (Düzenli Antrenman)',
    'Çok Hareketli (Ağır Antrenman)'
  ];

  @override
  void dispose() {
    _adKontrolcusu.dispose();
    _soyadKontrolcusu.dispose();
    _yasKontrolcusu.dispose();
    _epostaKontrolcusu.dispose();
    _sifreKontrolcusu.dispose();
    _boyKontrolcusu.dispose();
    _kiloKontrolcusu.dispose();
    super.dispose();
  }

  Future<void> _kayitOl() async {
    HapticFeedback.mediumImpact();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _yukleniyor = true;
    });

    try {
      final authServisi = Provider.of<AuthServisi>(context, listen: false);
      await authServisi.kayitOl(
        ad: _adKontrolcusu.text,
        soyad: _soyadKontrolcusu.text,
        yas: int.parse(_yasKontrolcusu.text),
        eposta: _epostaKontrolcusu.text,
        sifre: _sifreKontrolcusu.text,
        boy: double.parse(_boyKontrolcusu.text),
        kilo: double.parse(_kiloKontrolcusu.text),
        cinsiyet: _secilenCinsiyet,
        hareketSeviyesi: _secilenHareket,
      );
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: UygulamaRenkleri.hata,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _yukleniyor = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Profilini Oluştur'),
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
              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Aramıza Katıl',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Yapay zeka analizini başlatabilmemiz için bilgilerini doldur.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: UygulamaRenkleri.metinIkincil,
                        ),
                      ),
                      const SizedBox(height: 28),
                      GlassKart(
                        borderRadius: 28,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // AD VE SOYAD
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _adKontrolcusu,
                                    decoration: _inputDecor('Ad'),
                                    validator: (deger) =>
                                        (deger == null || deger.isEmpty) ? 'Ad boş olamaz' : null,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    controller: _soyadKontrolcusu,
                                    decoration: _inputDecor('Soyad'),
                                    validator: (deger) =>
                                        (deger == null || deger.isEmpty) ? 'Soyad boş olamaz' : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // YAŞ VE CİNSİYET
                            Row(
                              children: [
                                Expanded(
                                  flex: 1,
                                  child: TextFormField(
                                    controller: _yasKontrolcusu,
                                    keyboardType: TextInputType.number,
                                    decoration: _inputDecor('Yaş'),
                                    validator: (deger) {
                                      if (deger == null || deger.isEmpty) return 'Gerekli';
                                      if (int.tryParse(deger) == null) return 'Geçersiz';
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: DropdownButtonFormField<String>(
                                    value: _secilenCinsiyet,
                                    decoration: _inputDecor('Cinsiyet'),
                                    dropdownColor: UygulamaRenkleri.yuzey,
                                    items: _cinsiyetSecenekleri.map((String secenek) {
                                      return DropdownMenuItem<String>(
                                        value: secenek,
                                        child: Text(secenek, style: const TextStyle(color: Colors.white)),
                                      );
                                    }).toList(),
                                    onChanged: (yeniDeger) {
                                      if (yeniDeger != null) {
                                        setState(() {
                                          _secilenCinsiyet = yeniDeger;
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // BOY VE KİLO
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _boyKontrolcusu,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    decoration: _inputDecor('Boy (cm)', suffix: 'cm'),
                                    validator: (deger) {
                                      if (deger == null || deger.isEmpty) return 'Gerekli';
                                      if (double.tryParse(deger) == null) return 'Geçersiz';
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    controller: _kiloKontrolcusu,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    decoration: _inputDecor('Kilo (kg)', suffix: 'kg'),
                                    validator: (deger) {
                                      if (deger == null || deger.isEmpty) return 'Gerekli';
                                      if (double.tryParse(deger) == null) return 'Geçersiz';
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // HAREKET DURUMU
                            DropdownButtonFormField<String>(
                              value: _secilenHareket,
                              decoration: _inputDecor('Aktivite Seviyesi'),
                              dropdownColor: UygulamaRenkleri.yuzey,
                              items: _hareketSecenekleri.map((String secenek) {
                                return DropdownMenuItem<String>(
                                  value: secenek,
                                  child: Text(
                                    secenek,
                                    style: const TextStyle(color: Colors.white, fontSize: 13),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                              onChanged: (yeniDeger) {
                                if (yeniDeger != null) {
                                  setState(() {
                                    _secilenHareket = yeniDeger;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 16),

                            // EPOSTA
                            TextFormField(
                              controller: _epostaKontrolcusu,
                              keyboardType: TextInputType.emailAddress,
                              decoration: _inputDecor('E-posta', icon: Icons.email_outlined),
                              validator: (deger) {
                                if (deger == null || deger.isEmpty) return 'E-posta girin';
                                if (!deger.contains('@')) return 'Geçerli bir e-posta girin';
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // SIFRE
                            TextFormField(
                              controller: _sifreKontrolcusu,
                              obscureText: true,
                              decoration: _inputDecor('Şifre', icon: Icons.lock_outline),
                              validator: (deger) {
                                if (deger == null || deger.isEmpty) return 'Şifre girin';
                                if (deger.length < 6) return 'En az 6 karakter olmalıdır';
                                return null;
                              },
                            ),
                            const SizedBox(height: 28),

                            // KAYIT OL BUTONU
                            _yukleniyor
                                ? const Center(
                                    child: CircularProgressIndicator(color: UygulamaRenkleri.birincil),
                                  )
                                : Container(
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
                                    child: ElevatedButton(
                                      onPressed: _kayitOl,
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
                                        'Kayıt Ol',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                      ),
                                    ),
                                  ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Zaten hesabın var mı?',
                            style: TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 14),
                          ),
                          TextButton(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              Navigator.push(
                                context,
                                SayfaGecisi.olustur(const GirisEkrani()),
                              );
                            },
                            child: const Text(
                              'Giriş Yap',
                              style: TextStyle(
                                color: UygulamaRenkleri.birincil,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecor(String label, {IconData? icon, String? suffix}) {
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
