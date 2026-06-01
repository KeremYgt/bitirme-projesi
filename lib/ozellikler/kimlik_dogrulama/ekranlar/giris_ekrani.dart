import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../../cekirdek/tema/glass_kart.dart';
import '../../../cekirdek/tema/sayfa_gecisleri.dart';
import '../saglayicilar/auth_servisi.dart';
import 'kayit_ekrani.dart';

class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key});

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> {
  final _formKey = GlobalKey<FormState>();
  final _epostaKontrolcusu = TextEditingController();
  final _sifreKontrolcusu = TextEditingController();
  bool _yukleniyor = false;

  @override
  void dispose() {
    _epostaKontrolcusu.dispose();
    _sifreKontrolcusu.dispose();
    super.dispose();
  }

  Future<void> _girisYap() async {
    HapticFeedback.mediumImpact();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _yukleniyor = true;
    });

    try {
      final authServisi = Provider.of<AuthServisi>(context, listen: false);
      await authServisi.girisYap(
        _epostaKontrolcusu.text,
        _sifreKontrolcusu.text,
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
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Floating Glass Logo icon
                        Center(
                          child: GlassKart(
                            borderRadius: 24,
                            padding: const EdgeInsets.all(20),
                            borderColor: UygulamaRenkleri.birincil.withValues(alpha: 0.2),
                            child: const Icon(
                              Icons.fitness_center_rounded,
                              size: 54,
                              color: UygulamaRenkleri.birincil,
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        const Text(
                          'Tekrar Hoş Geldin',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Devam etmek için giriş bilgilerini gir',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: UygulamaRenkleri.metinIkincil,
                          ),
                        ),
                        const SizedBox(height: 40),
                        GlassKart(
                          borderRadius: 28,
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _epostaKontrolcusu,
                                keyboardType: TextInputType.emailAddress,
                                decoration: InputDecoration(
                                  labelText: 'E-posta',
                                  prefixIcon: const Icon(Icons.email_outlined, color: UygulamaRenkleri.birincil),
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
                                ),
                                validator: (deger) {
                                  if (deger == null || deger.isEmpty) {
                                    return 'Lütfen e-posta adresinizi girin';
                                  }
                                  if (!deger.contains('@')) {
                                    return 'Geçerli bir e-posta adresi girin';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _sifreKontrolcusu,
                                obscureText: true,
                                decoration: InputDecoration(
                                  labelText: 'Şifre',
                                  prefixIcon: const Icon(Icons.lock_outline, color: UygulamaRenkleri.birincil),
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
                                ),
                                validator: (deger) {
                                  if (deger == null || deger.isEmpty) {
                                    return 'Lütfen şifrenizi girin';
                                  }
                                  if (deger.length < 6) {
                                    return 'Şifre en az 6 karakter olmalıdır';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 28),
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
                                        onPressed: _girisYap,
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
                                          'Giriş Yap',
                                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                        ),
                                      ),
                                    ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Hesabın yok mu?',
                              style: TextStyle(color: UygulamaRenkleri.metinIkincil, fontSize: 14),
                            ),
                            TextButton(
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                Navigator.push(
                                  context,
                                  SayfaGecisi.olustur(const KayitEkrani()),
                                );
                              },
                              child: const Text(
                                'Kayıt Ol',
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
