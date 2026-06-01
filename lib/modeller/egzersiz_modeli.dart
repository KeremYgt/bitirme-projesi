import 'package:cloud_firestore/cloud_firestore.dart';

class Egzersiz {
  final String id;
  final String isim;
  final String aciklama;
  final Map<String, double> kasEtkisi;

  Egzersiz({
    required this.id,
    required this.isim,
    required this.aciklama,
    required this.kasEtkisi,
  });

  factory Egzersiz.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    
    // kasEtkisi haritasını parse etme
    Map<String, double> parseKasEtkisi = {};
    if (data['kasEtkisi'] != null) {
      final Map<String, dynamic> rawMap = data['kasEtkisi'];
      rawMap.forEach((key, value) {
        parseKasEtkisi[key] = (value as num).toDouble();
      });
    }

    return Egzersiz(
      id: doc.id,
      isim: data['isim'] ?? 'İsimsiz Egzersiz',
      aciklama: data['aciklama'] ?? 'Açıklama bulunamadı.',
      kasEtkisi: parseKasEtkisi,
    );
  }
}
