import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../modeller/egzersiz_modeli.dart';

class AntrenmanSaglayici with ChangeNotifier {
  List<Egzersiz> _egzersizler = [];
  bool _yukleniyor = false;
  String? _hata;

  List<Egzersiz> get egzersizler => _egzersizler;
  bool get yukleniyor => _yukleniyor;
  String? get hata => _hata;

  Future<void> egzersizleriGetir() async {
    _yukleniyor = true;
    _hata = null;
    notifyListeners();

    try {
      final QuerySnapshot snapshot = await FirebaseFirestore.instance.collection('egzersizler').get();
      
      _egzersizler = snapshot.docs.map((doc) => Egzersiz.fromFirestore(doc)).toList();
      
      if (_egzersizler.isEmpty) {
        _hata = 'Henüz veritabanında egzersiz bulunmamaktadır.';
      }
    } catch (e) {
      _hata = 'Veriler yüklenirken bir hata oluştu: $e';
    }

    _yukleniyor = false;
    notifyListeners();
  }
}
