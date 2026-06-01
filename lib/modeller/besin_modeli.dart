import 'package:cloud_firestore/cloud_firestore.dart';

class Besin {
  final String id;
  final String isim;
  final String kategori;
  final double kalori; // 100g için kcal
  final double protein; // 100g için gram
  final double karbonhidrat; // 100g için gram
  final double yag; // 100g için gram

  Besin({
    required this.id,
    required this.isim,
    required this.kategori,
    required this.kalori,
    required this.protein,
    required this.karbonhidrat,
    required this.yag,
  });

  // Firestore'dan veri okuma için
  factory Besin.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Besin(
      id: doc.id,
      isim: data['isim'] ?? 'İsimsiz Besin',
      kategori: data['kategori'] ?? 'Diğer',
      kalori: (data['kalori'] ?? 0.0).toDouble(),
      protein: (data['protein'] ?? 0.0).toDouble(),
      karbonhidrat: (data['karbonhidrat'] ?? 0.0).toDouble(),
      yag: (data['yag'] ?? 0.0).toDouble(),
    );
  }

  // Map'ten nesne oluşturmak için (Local database için)
  factory Besin.fromMap(Map<String, dynamic> map, String id) {
    return Besin(
      id: id,
      isim: map['isim'] ?? 'İsimsiz Besin',
      kategori: map['kategori'] ?? 'Diğer',
      kalori: (map['kalori'] ?? 0.0).toDouble(),
      protein: (map['protein'] ?? 0.0).toDouble(),
      karbonhidrat: (map['karbonhidrat'] ?? 0.0).toDouble(),
      yag: (map['yag'] ?? 0.0).toDouble(),
    );
  }

  // Veritabanına kaydetmek için Map dönüşümü
  Map<String, dynamic> toMap() {
    return {
      'isim': isim,
      'kategori': kategori,
      'kalori': kalori,
      'protein': protein,
      'karbonhidrat': karbonhidrat,
      'yag': yag,
    };
  }

  // Belirli bir gramaj için besin değerlerini hesaplar
  Map<String, double> degerleriHesapla(double gram) {
    final oran = gram / 100.0;
    return {
      'kalori': double.parse((kalori * oran).toStringAsFixed(1)),
      'protein': double.parse((protein * oran).toStringAsFixed(1)),
      'karbonhidrat': double.parse((karbonhidrat * oran).toStringAsFixed(1)),
      'yag': double.parse((yag * oran).toStringAsFixed(1)),
    };
  }
}
