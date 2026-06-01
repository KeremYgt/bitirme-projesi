import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthServisi {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Kullanıcı durumu değişikliğini dinleme (giriş yapmış mı/yapmamış mı)
  Stream<User?> get kullaniciDurumu => _auth.authStateChanges();

  // Mevcut kullanıcıyı alma
  User? get mevcutKullanici => _auth.currentUser;

  // E-posta ve şifre ile giriş yapma
  Future<UserCredential?> girisYap(String eposta, String sifre) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: eposta.trim(),
        password: sifre,
      );
    } catch (e) {
      throw Exception(_firebaseHataCevir(e));
    }
  }

  // Yeni kullanıcı kayıt etme ve Firestore'a verilerini kaydetme
  Future<UserCredential?> kayitOl({
    required String ad,
    required String soyad,
    required int yas,
    required String eposta,
    required String sifre,
    required double boy,
    required double kilo,
    required String cinsiyet,
    required String hareketSeviyesi,
  }) async {
    UserCredential? userCredential;
    try {
      // 1. Firebase Auth'ta hesap oluştur
      userCredential = await _auth.createUserWithEmailAndPassword(
        email: eposta.trim(),
        password: sifre,
      );

      // 2. Kullanıcı verilerini Firestore'a kaydet
      if (userCredential.user != null) {
        try {
          await _firestore.collection('kullanicilar').doc(userCredential.user!.uid).set({
            'ad': ad.trim(),
            'soyad': soyad.trim(),
            'yas': yas,
            'eposta': eposta.trim(),
            'boy': boy,
            'kilo': kilo,
            'cinsiyet': cinsiyet,
            'hareketSeviyesi': hareketSeviyesi,
            'kayitTarihi': FieldValue.serverTimestamp(),
          });
        } catch (dbError) {
          // Firestore kaydı başarısız olursa, auth kaydını da temizle
          await userCredential.user!.delete();
          rethrow;
        }
      }

      return userCredential;
    } catch (e) {
      throw Exception(_firebaseHataCevir(e));
    }
  }

  // Çıkış yapma
  Future<void> cikisYap() async {
    await _auth.signOut();
  }

  // Hataları Türkçeye çeviren yardımcı fonksiyon
  String _firebaseHataCevir(dynamic e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'user-not-found':
          return 'Bu e-posta adresine ait bir hesap bulunamadı.';
        case 'wrong-password':
          return 'Hatalı şifre girdiniz.';
        case 'email-already-in-use':
          return 'Bu e-posta adresi zaten kullanımda.';
        case 'weak-password':
          return 'Şifreniz çok zayıf. Daha güçlü bir şifre belirleyin.';
        case 'invalid-email':
          return 'Geçersiz e-posta formatı.';
        default:
          return 'Bir hata oluştu: ${e.message}';
      }
    }
    return e.toString();
  }
}
