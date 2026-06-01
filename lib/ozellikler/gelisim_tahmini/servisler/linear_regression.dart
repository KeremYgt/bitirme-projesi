import 'dart:math';

class LinearRegression {
  final List<double> x;
  final List<double> y;
  double slope = 0.0;
  double intercept = 0.0;

  LinearRegression(this.x, this.y) {
    if (x.length != y.length || x.isEmpty) {
      return;
    }
    
    int n = x.length;
    double sumX = 0.0;
    double sumY = 0.0;
    double sumXY = 0.0;
    double sumXX = 0.0;

    for (int i = 0; i < n; i++) {
      sumX += x[i];
      sumY += y[i];
      sumXY += x[i] * y[i];
      sumXX += x[i] * x[i];
    }

    double denominator = n * sumXX - sumX * sumX;
    if (denominator == 0) {
      slope = 0.0;
      intercept = sumY / n;
    } else {
      slope = (n * sumXY - sumX * sumY) / denominator;
      intercept = (sumY - slope * sumX) / n;
    }
  }

  double predict(double inputX) {
    return slope * inputX + intercept;
  }
}

class TahminVerisi {
  final int hafta;
  final double kilo;
  final double yagOrani;
  final double guc; // Kaldırılan max ağırlık

  TahminVerisi({
    required this.hafta,
    required this.kilo,
    required this.yagOrani,
    required this.guc,
  });
}

class GelisimTahminMotoru {
  // Haftalık veriler (uzunluğu 4 olmalı)
  final List<double> kilolar;
  final List<double> kaloriler;
  final List<double> yagOranlari;
  final List<double> gucler;

  // Hedefler
  final double hedefKalori;
  final int antrenmanSikligi; // Haftalık antrenman gün sayısı

  GelisimTahminMotoru({
    required this.kilolar,
    required this.kaloriler,
    required this.yagOranlari,
    required this.gucler,
    required this.hedefKalori,
    required this.antrenmanSikligi,
  });

  Map<String, dynamic> tahminEt() {
    List<double> haftalar = [1.0, 2.0, 3.0, 4.0];

    // Geçmiş verilerin regresyonu
    LinearRegression kiloReg = LinearRegression(haftalar, kilolar);
    LinearRegression yagReg = LinearRegression(haftalar, yagOranlari);
    LinearRegression gucReg = LinearRegression(haftalar, gucler);

    // Ortalama geçmiş kalori
    double ortalamaGecmisKalori = kaloriler.reduce((a, b) => a + b) / kaloriler.length;
    double kaloriFarki = hedefKalori - ortalamaGecmisKalori;

    // Kilo Eğim Ayarlaması: 1100 kcal fark haftada 1 kg kilo değişimini etkiler (yaklaşık)
    double kiloEgimiAyarlama = kaloriFarki / 1100.0;
    double yeniKiloEgimi = kiloReg.slope + (kiloEgimiAyarlama * 0.15); // Gerçekçi olması için faktörle çarpıyoruz

    // Yağ Oranı Eğim Ayarlaması: Kalori fazlası yağ oranını artırır, kalori açığı azaltır
    double yagEgimiAyarlama = 0.0;
    if (kaloriFarki > 0) {
      // Kalori fazlası var. Antrenman sıklığı yüksekse yağlanma daha az olur (kas yapımı artar)
      double kasYapimiKatkisi = min(1.0, antrenmanSikligi / 5.0);
      yagEgimiAyarlama = (kaloriFarki / 5000.0) * (1.0 - (kasYapimiKatkisi * 0.5));
    } else if (kaloriFarki < 0) {
      // Kalori açığı var. Yağ oranı azalacaktır.
      yagEgimiAyarlama = kaloriFarki / 8000.0;
    }
    double yeniYagEgimi = yagReg.slope + yagEgimiAyarlama;

    // Güç Gelişimi Ayarlaması: Enerji fazlası ve antrenman sıklığı gücü artırır
    double gucEgimiAyarlama = 1.0;
    if (kaloriFarki > 0) {
      gucEgimiAyarlama += (kaloriFarki / 1000.0) * 0.2;
    } else if (kaloriFarki < 0) {
      gucEgimiAyarlama += (kaloriFarki / 1000.0) * 0.4; // Kalori açığı güç artışını yavaşlatır
    }
    // Antrenman sıklığı çarpanı
    gucEgimiAyarlama *= (antrenmanSikligi / 4.0);
    double yeniGucEgimi = gucReg.slope * max(0.2, gucEgimiAyarlama);
    if (yeniGucEgimi == 0 && gucReg.slope == 0) {
      // Eğer hiç eğim yoksa ve antrenman yapılıyorsa hafif bir doğal güç artışı ekle
      yeniGucEgimi = (antrenmanSikligi >= 3) ? 0.5 : 0.1;
    }

    // Gelecek 4 haftanın tahmini (Hafta 5, 6, 7, 8)
    List<TahminVerisi> tahminler = [];
    double sonKilo = kilolar.last;
    double sonYag = yagOranlari.last;
    double sonGuc = gucler.last;

    for (int i = 1; i <= 4; i++) {
      double tahminKilo = sonKilo + (yeniKiloEgimi * i);
      double tahminYag = sonYag + (yeniYagEgimi * i);
      double tahminGuc = sonGuc + (yeniGucEgimi * i);

      // Sınırlandırmalar (Gerçekçi limitler)
      tahminYag = max(3.0, min(50.0, tahminYag));
      tahminKilo = max(30.0, min(200.0, tahminKilo));
      tahminGuc = max(0.0, tahminGuc);

      tahminler.add(TahminVerisi(
        hafta: 4 + i,
        kilo: double.parse(tahminKilo.toStringAsFixed(1)),
        yagOrani: double.parse(tahminYag.toStringAsFixed(1)),
        guc: double.parse(tahminGuc.toStringAsFixed(1)),
      ));
    }

    // Plato Algılama (Son 3 haftadaki değişim çok azsa plato var demektir)
    bool kiloPlato = (kilolar[3] - kilolar[1]).abs() < 0.2;
    bool gucPlato = (gucler[3] - gucler[1]).abs() < 1.0;
    bool platoVar = kiloPlato || gucPlato;

    // Öneriler oluşturma
    List<String> oneriler = [];
    if (platoVar) {
      oneriler.add("⚠️ Gelişiminizde Plato (Durgunluk) tespit edildi!");
      if (kiloPlato) {
        if (kaloriFarki > 0) {
          oneriler.add("💡 Kilo artışınız durmuş durumda. Günlük kalori alımınızı 200-300 kcal artırmayı deneyin.");
        } else {
          oneriler.add("💡 Kilo vermeniz durmuş durumda. Günlük kalorinizi 150-200 kcal azaltmayı veya kardiyo eklemeyi düşünün.");
        }
      }
      if (gucPlato) {
        oneriler.add("💡 Güç artışınız duraksamış. Antrenman hacmini (set/tekrar) değiştirin veya 1 hafta 'Deload' (hafif antrenman) uygulayarak vücudunuzu dinlendirin.");
      }
    } else {
      oneriler.add("✅ Harika gidiyorsunuz! Gelişim eğriniz istikrarlı görünüyor.");
      if (kaloriFarki > 0 && yeniKiloEgimi > 0) {
        oneriler.add("💪 Temiz bir hacim kazanma (Bulk) sürecindesiniz. Protein alımını yüksek tutmaya devam edin.");
      } else if (kaloriFarki < 0 && yeniKiloEgimi < 0) {
        oneriler.add("🔥 Başarılı bir şekilde yağ yakımına (Definasyon) devam ediyorsunuz. Kas kütlenizi korumak için ağırlık kaldırmayı aksatmayın.");
      }
    }

    if (hedefKalori < 1500) {
      oneriler.add("⚠️ Dikkat: Hedef kalori alımınız çok düşük. Kas kaybını önlemek için daha kademeli bir düşüş uygulayın.");
    }
    if (antrenmanSikligi < 3) {
      oneriler.add("💡 Haftada en az 3 gün direnç antrenmanı yapmak, kas gelişimini ve yağ yakımını hızlandıracaktır.");
    }

    return {
      'tahminler': tahminler,
      'plato': platoVar,
      'kiloEgimi': yeniKiloEgimi,
      'yagEgimi': yeniYagEgimi,
      'gucEgimi': yeniGucEgimi,
      'oneriler': oneriler,
    };
  }
}
