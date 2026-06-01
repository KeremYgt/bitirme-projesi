import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class DatabaseSeeder {
  static Future<bool> egzersizleriDoldur() async {
    try {
      final firestore = FirebaseFirestore.instance;
      final collection = firestore.collection('egzersizler');

      // Eğer zaten veri varsa tekrar eklememek için kontrol edilebilir
      final snapshot = await collection.limit(1).get();
      if (snapshot.docs.isNotEmpty) {
        debugPrint('Egzersizler zaten veritabanında mevcut.');
        return true;
      }

    final List<Map<String, dynamic>> egzersizListesi = [
      // --- BICEPS ---
      {
        'isim': 'Barbell Curl',
        'aciklama': 'Ayakta halter ile yapılan temel pazu egzersizi.',
        'kasEtkisi': {'Biceps': 1.0, 'Ön Kol': 0.3},
      },
      {
        'isim': 'Dumbbell Curl',
        'aciklama': 'Dambıl ile yapılan standart biceps hareketi.',
        'kasEtkisi': {'Biceps': 0.9, 'Ön Kol': 0.2},
      },
      {
        'isim': 'Hammer Curl',
        'aciklama': 'Dambılları çekiç tutuşuyla kaldırarak yapılan biceps ve ön kol egzersizi.',
        'kasEtkisi': {'Biceps': 0.7, 'Ön Kol': 0.8},
      },
      {
        'isim': 'Preacher Curl',
        'aciklama': 'Sehpa üzerinde dirsekleri sabitleyerek yapılan izole biceps egzersizi.',
        'kasEtkisi': {'Biceps': 1.0},
      },
      {
        'isim': 'Cable Bicep Curl',
        'aciklama': 'Kablo makinesinde sürekli gerilim sağlayan biceps egzersizi.',
        'kasEtkisi': {'Biceps': 0.8, 'Ön Kol': 0.1},
      },

      // --- TRICEPS ---
      {
        'isim': 'Tricep Pushdown',
        'aciklama': 'Kablo makinesinde aşağı doğru itiş yaparak arka kolu çalıştırır.',
        'kasEtkisi': {'Triceps': 0.9},
      },
      {
        'isim': 'Skull Crusher',
        'aciklama': 'Yatarak alına doğru ağırlık indirilip kaldırılan arka kol egzersizi.',
        'kasEtkisi': {'Triceps': 1.0},
      },
      {
        'isim': 'Overhead Tricep Extension',
        'aciklama': 'Ağırlığı baş üstünden arkaya indirip kaldırarak yapılan egzersiz.',
        'kasEtkisi': {'Triceps': 0.8},
      },
      {
        'isim': 'Dips',
        'aciklama': 'Vücut ağırlığıyla yapılan, arka kol ve alt göğsü çalıştıran itiş egzersizi.',
        'kasEtkisi': {'Triceps': 0.8, 'Alt Göğüs': 0.6, 'Üst Göğüs': 0.2},
      },
      {
        'isim': 'Close-Grip Bench Press',
        'aciklama': 'Dar tutuşla yapılan bench press, tricepslere daha çok odaklanır.',
        'kasEtkisi': {'Triceps': 0.9, 'Üst Göğüs': 0.4, 'Alt Göğüs': 0.3},
      },

      // --- SIRT ---
      {
        'isim': 'Pull-up (Barfiks)',
        'aciklama': 'Kendi vücut ağırlığını yukarı çekerek yapılan temel sırt egzersizi.',
        'kasEtkisi': {'Sırt': 1.0, 'Biceps': 0.6},
      },
      {
        'isim': 'Lat Pulldown',
        'aciklama': 'Kablo makinesinde barı göğse doğru çekerek sırt kaslarını çalıştırır.',
        'kasEtkisi': {'Sırt': 0.9, 'Biceps': 0.5},
      },
      {
        'isim': 'Barbell Row',
        'aciklama': 'Eğilerek halteri karna doğru çekme egzersizi.',
        'kasEtkisi': {'Sırt': 1.0, 'Biceps': 0.4, 'Karın': 0.2},
      },
      {
        'isim': 'Seated Cable Row',
        'aciklama': 'Oturarak kablo makinesinde karna çekiş egzersizi.',
        'kasEtkisi': {'Sırt': 0.8, 'Biceps': 0.4},
      },
      {
        'isim': 'Deadlift',
        'aciklama': 'Yerden ağır bar kaldırma, tüm arka zinciri çalıştırır.',
        'kasEtkisi': {'Sırt': 0.7, 'Üst Bacak': 0.6, 'Kalf': 0.3, 'Karın': 0.5},
      },

      // --- KARIN ---
      {
        'isim': 'Crunch',
        'aciklama': 'Yerde yatarken üst gövdeyi hafifçe kaldırarak karın sıkıştırma.',
        'kasEtkisi': {'Karın': 1.0},
      },
      {
        'isim': 'Plank',
        'aciklama': 'Dirsekler ve ayak parmakları üzerinde sabit durarak merkez bölgesini çalıştırır.',
        'kasEtkisi': {'Karın': 0.9, 'Sırt': 0.3},
      },
      {
        'isim': 'Leg Raise',
        'aciklama': 'Yatarak veya asılarak bacakları yukarı kaldırma.',
        'kasEtkisi': {'Karın': 0.9, 'Üst Bacak': 0.3},
      },
      {
        'isim': 'Russian Twist',
        'aciklama': 'Oturur pozisyonda gövdeyi sağa sola döndürerek yan karın kaslarını çalıştırır.',
        'kasEtkisi': {'Karın': 0.8},
      },
      {
        'isim': 'Ab-Wheel Rollout',
        'aciklama': 'Tekerlek ile öne doğru uzanıp geri gelerek tüm karın kaslarını zorlar.',
        'kasEtkisi': {'Karın': 1.0, 'Sırt': 0.4},
      },

      // --- ALT GÖĞÜS ---
      {
        'isim': 'Decline Bench Press',
        'aciklama': 'Aşağı eğimli sehpada halter ile yapılan göğüs itiş.',
        'kasEtkisi': {'Alt Göğüs': 1.0, 'Triceps': 0.5},
      },
      {
        'isim': 'Cable Crossover (High to Low)',
        'aciklama': 'Kabloları yukarıdan aşağı doğru çekerek alt göğsü sıkıştırma.',
        'kasEtkisi': {'Alt Göğüs': 0.9},
      },
      {
        'isim': 'Chest Dips',
        'aciklama': 'Gövde öne eğik şekilde paralel barlarda inip kalkma.',
        'kasEtkisi': {'Alt Göğüs': 0.9, 'Triceps': 0.6},
      },
      {
        'isim': 'Decline Dumbbell Press',
        'aciklama': 'Aşağı eğimli sehpada dambıl ile itiş.',
        'kasEtkisi': {'Alt Göğüs': 0.8, 'Triceps': 0.4},
      },
      {
        'isim': 'Decline Dumbbell Fly',
        'aciklama': 'Aşağı eğimli sehpada kolları yana açıp kapatma.',
        'kasEtkisi': {'Alt Göğüs': 0.8},
      },

      // --- ÜST GÖĞÜS ---
      {
        'isim': 'Incline Bench Press',
        'aciklama': 'Yukarı eğimli sehpada halter ile yapılan göğüs itiş.',
        'kasEtkisi': {'Üst Göğüs': 1.0, 'Triceps': 0.5},
      },
      {
        'isim': 'Incline Dumbbell Press',
        'aciklama': 'Yukarı eğimli sehpada dambıl ile itiş.',
        'kasEtkisi': {'Üst Göğüs': 0.9, 'Triceps': 0.4},
      },
      {
        'isim': 'Incline Dumbbell Fly',
        'aciklama': 'Yukarı eğimli sehpada kolları yana açıp kapatma.',
        'kasEtkisi': {'Üst Göğüs': 0.8},
      },
      {
        'isim': 'Low to High Cable Crossover',
        'aciklama': 'Kabloları aşağıdan yukarı doğru çekerek üst göğsü sıkıştırma.',
        'kasEtkisi': {'Üst Göğüs': 0.9},
      },
      {
        'isim': 'Incline Machine Press',
        'aciklama': 'Makinede yukarı eğimli göğüs itişi.',
        'kasEtkisi': {'Üst Göğüs': 0.8, 'Triceps': 0.4},
      },

      // --- ÜST BACAK ---
      {
        'isim': 'Squat',
        'aciklama': 'Omuzda halter ile çömelip kalkma. Temel bacak egzersizi.',
        'kasEtkisi': {'Üst Bacak': 1.0, 'Kalf': 0.3, 'Karın': 0.3, 'Sırt': 0.2},
      },
      {
        'isim': 'Leg Press',
        'aciklama': 'Makinede ayaklarla ağırlık itme.',
        'kasEtkisi': {'Üst Bacak': 0.9, 'Kalf': 0.2},
      },
      {
        'isim': 'Lunges',
        'aciklama': 'Adım atarak tek bacak üzerine çömelme.',
        'kasEtkisi': {'Üst Bacak': 0.8, 'Kalf': 0.3},
      },
      {
        'isim': 'Leg Extension',
        'aciklama': 'Makinede oturarak bacakları ileri doğru uzatma (izole ön bacak).',
        'kasEtkisi': {'Üst Bacak': 1.0},
      },
      {
        'isim': 'Romanian Deadlift',
        'aciklama': 'Dizleri hafif bükük tutarak halteri aşağı indirip kaldırma (arka bacak odaklı).',
        'kasEtkisi': {'Üst Bacak': 0.8, 'Sırt': 0.5},
      },

      // --- KALF ---
      {
        'isim': 'Standing Calf Raise',
        'aciklama': 'Ayakta durarak parmak ucuna yükselme.',
        'kasEtkisi': {'Kalf': 1.0},
      },
      {
        'isim': 'Seated Calf Raise',
        'aciklama': 'Oturarak makinede parmak ucuna yükselme.',
        'kasEtkisi': {'Kalf': 0.9},
      },
      {
        'isim': 'Leg Press Calf Raise',
        'aciklama': 'Leg press makinesinde sadece ayak uçlarıyla ağırlık itme.',
        'kasEtkisi': {'Kalf': 0.8},
      },
      {
        'isim': 'Donkey Calf Raise',
        'aciklama': 'Gövde öne eğikken sırtta ağırlıkla parmak ucuna yükselme.',
        'kasEtkisi': {'Kalf': 0.9},
      },
      {
        'isim': 'Single Leg Calf Raise',
        'aciklama': 'Tek bacak üzerinde parmak ucuna yükselerek kalf çalıştırma.',
        'kasEtkisi': {'Kalf': 1.0},
      },
    ];

      WriteBatch batch = firestore.batch();

      for (var egzersiz in egzersizListesi) {
        DocumentReference docRef = collection.doc();
        batch.set(docRef, egzersiz);
      }

      await batch.commit();
      debugPrint('40 Egzersiz başarıyla eklendi.');
      return true;
    } catch (e) {
      debugPrint('Egzersizler eklenirken hata: $e');
      return false;
    }
  }

  static Future<void> omuzlariEkle() async {
    try {
      final firestore = FirebaseFirestore.instance;
      final collection = firestore.collection('egzersizler');

      final query = await collection.where('isim', isEqualTo: 'Military Press').limit(1).get();
      if (query.docs.isNotEmpty) {
        debugPrint('Omuz egzersizleri zaten mevcut.');
        return;
      }

      final List<Map<String, dynamic>> omuzListesi = [
        {
          'isim': 'Military Press',
          'aciklama': 'Ayakta halter baş üstüne itilerek yapılan temel omuz egzersizi.',
          'kasEtkisi': {'Omuz': 1.0, 'Triceps': 0.4},
        },
        {
          'isim': 'Dumbbell Lateral Raise',
          'aciklama': 'Dambıllarla yana doğru açılarak yapılan izole yan omuz egzersizi.',
          'kasEtkisi': {'Omuz': 1.0},
        },
        {
          'isim': 'Dumbbell Front Raise',
          'aciklama': 'Dambıllarla öne doğru kaldırılarak yapılan ön omuz egzersizi.',
          'kasEtkisi': {'Omuz': 1.0},
        },
        {
          'isim': 'Reverse Dumbbell Fly (Rear Delt)',
          'aciklama': 'Eğilerek dambılları yana açarak yapılan arka omuz egzersizi.',
          'kasEtkisi': {'Omuz': 1.0, 'Sırt': 0.3},
        },
        {
          'isim': 'Dumbbell Shrug',
          'aciklama': 'Dambılları yukarı silkerek yapılan trapez egzersizi.',
          'kasEtkisi': {'Omuz': 0.8, 'Sırt': 0.5},
        },
        {
          'isim': 'Shoulder Press Machine',
          'aciklama': 'Omuz pres makinesinde baş üstüne itiş.',
          'kasEtkisi': {'Omuz': 1.0, 'Triceps': 0.3},
        },
      ];

      WriteBatch batch = firestore.batch();
      for (var egzersiz in omuzListesi) {
        DocumentReference docRef = collection.doc();
        batch.set(docRef, egzersiz);
      }
      await batch.commit();
      debugPrint('Omuz egzersizleri başarıyla eklendi.');
    } catch (e) {
      debugPrint('Omuz egzersizleri eklenirken hata: $e');
    }
  }
}
