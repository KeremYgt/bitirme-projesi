import 'package:flutter/material.dart';

class UygulamaRenkleri {
  // Karanlık Tema Arka Planları
  static const Color arkaPlan = Color(0xFF0A0A0E); // Daha derin uzay siyahı
  static const Color arkaPlanDegradeBasla = Color(0xFF0A0A0E);
  static const Color arkaPlanDegradeBitir = Color(0xFF161224); // Koyu mor geçişli derinlik
  static const Color yuzey = Color(0xFF13131A); // Şeffaflığa uygun koyu yüzey
  
  // Vurgular (Neon Yeşil & Koyu Mor)
  static const Color birincil = Color(0xFF00E676); // Neon Yeşil
  static const Color ikincil = Color(0xFF651FFF); // Koyu Mor
  static const Color vurgu = Color(0xFF00B0FF); // Açık Mavi
  static const Color neonPembe = Color(0xFFFF007F); // Ekstra parlaklık için neon pembe
  
  // Cam Efekti Renkleri
  static Color glassArkaPlan = const Color(0xFFFFFFFF).withValues(alpha: 0.03);
  static Color glassKenarlik = const Color(0xFFFFFFFF).withValues(alpha: 0.08);
  static Color glassGolgeler = const Color(0xFF000000).withValues(alpha: 0.4);
  
  // Metin
  static const Color metinBirincil = Color(0xFFFFFFFF);
  static const Color metinIkincil = Color(0xFF9E9EAF); // Okunabilir gri
  
  // Yardımcı
  static const Color hata = Color(0xFFFF5252);
  static const Color basari = Color(0xFF00E676);
}

