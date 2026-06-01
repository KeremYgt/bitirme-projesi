import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'cekirdek/tema/uygulama_temasi.dart';
import 'ozellikler/tanitim/ekranlar/tanitim_ekrani.dart';
import 'ozellikler/ana_menu/ekranlar/ana_ekran.dart';
import 'ozellikler/antrenman/saglayicilar/antrenman_saglayici.dart';
import 'ozellikler/kimlik_dogrulama/saglayicilar/auth_servisi.dart';
import 'ozellikler/kimlik_dogrulama/ekranlar/giris_ekrani.dart';
import 'package:firebase_auth/firebase_auth.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print(
      "🔥 Firebase BAŞARIYLA başlatıldı ve aktif!",
    ); // Bağlantı başarılıysa bunu yazar
  } catch (e) {
    print("❌ Firebase başlatılamadı! Hata: $e"); // Bir sorun varsa hatayı basar
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AntrenmanSaglayici()),
        Provider(create: (_) => AuthServisi()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fitness & Nutrition App',
      debugShowCheckedModeBanner: false,
      theme: UygulamaTemasi.karanlikTema,
      home: const AuthYonlendirici(),
    );
  }
}

class AuthYonlendirici extends StatelessWidget {
  const AuthYonlendirici({super.key});

  @override
  Widget build(BuildContext context) {
    final authServisi = Provider.of<AuthServisi>(context, listen: false);

    return StreamBuilder<User?>(
      stream: authServisi.kullaniciDurumu,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          // Kullanıcı giriş yapmışsa Ana Ekran'a yönlendir
          return const AnaEkran();
        } else {
          // Kullanıcı giriş yapmamışsa, ilk defa mı giriyor kontrol et
          return FutureBuilder<SharedPreferences>(
            future: SharedPreferences.getInstance(),
            builder: (context, prefsSnapshot) {
              if (prefsSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }

              final bool ilkGiris = prefsSnapshot.data?.getBool('ilk_giris') ?? true;

              if (ilkGiris) {
                return const TanitimEkrani();
              } else {
                return const GirisEkrani();
              }
            },
          );
        }
      },
    );
  }
}
