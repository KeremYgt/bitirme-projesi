import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';

class GeminiServisi {
  static const String modelName = 'gemini-2.5-flash';

  static Map<String, dynamic> _parseJsonResponse(String text) {
    String cleanText = text.trim();
    if (cleanText.startsWith('```')) {
      final firstNewLine = cleanText.indexOf('\n');
      final lastBackticks = cleanText.lastIndexOf('```');
      if (firstNewLine != -1 && lastBackticks != -1 && lastBackticks > firstNewLine) {
        cleanText = cleanText.substring(firstNewLine, lastBackticks).trim();
      } else {
        cleanText = cleanText.replaceAll('```json', '').replaceAll('```', '').trim();
      }
    }
    return jsonDecode(cleanText);
  }

  static Future<String> getApiKey() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('sistem').doc('ayarlar').get();
      if (doc.exists) {
        final data = doc.data();
        if (data != null && data.containsKey('gemini_api_key')) {
          final String key = data['gemini_api_key'] as String;
          if (key.isNotEmpty) return key;
        }
      }
      
      // Veritabanında yoksa veya boşsa, sağlanan API anahtarını yerleştirip döndür
      final String defaultKey = '';
      await FirebaseFirestore.instance.collection('sistem').doc('ayarlar').set({
        'gemini_api_key': defaultKey,
      }, SetOptions(merge: true));
      
      return defaultKey;
    } catch (e) {
      // Çevrimdışı / yetki hatası durumunda doğrudan yedek anahtarı döndürr
      return '';
    }
  }

  static Future<Map<String, dynamic>> generateFitnessProgram({
    required String apiKey,
    required Map<String, dynamic> userProfile,
    required String hedef,
    required int antrenmanGunleri,
    required List<String> availableExercises,
  }) async {
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent?key=$apiKey',
    );

    final prompt = '''
Sen profesyonel bir fitness antrenörüsün. Sana verilen kullanıcı bilgilerine ve hedefine göre haftalık bir antrenman programı oluşturacaksın.
Kullanıcı Bilgileri:
- Cinsiyet: ${userProfile['cinsiyet'] ?? 'Erkek'}
- Kilo: ${userProfile['kilo'] ?? '75'} kg
- Boy: ${userProfile['boy'] ?? '175'} cm
- Yaş: ${userProfile['yas'] ?? '25'}
- Aktivite Seviyesi: ${userProfile['hareketSeviyesi'] ?? 'Orta Seviye'}
- Hedef: $hedef (Bulk, Definasyon veya Kilo Koruma)
- Haftalık Antrenman Gün Sayısı: $antrenmanGunleri gün

Antrenman Programlama Prensipleri:
1. Seçilen hareketler birbirini tamamlayan dengeli bir rutine sahip olmalıdır (bölgesel split, PPL veya upper-lower mantığına uygun olmalı).
2. Büyük kas grupları (Göğüs, Sırt, Bacak) için güne en etkili bileşik (compound) hareketlerle başla (örneğin Bench Press, Barbell Row, Squat vb.), sonrasında izole veya makine hareketlerine geç.
3. Birbiriyle çelişen veya alakasız hareketleri aynı günün programına düzensizce doldurma. Program profesyonel ve takip edilebilir olsun.
4. Her gün için 4 ile 7 arasında hareket ekle.

Kurallar:
1. Sadece aşağıda listelenen hareketlerden seçerek programı oluşturmalısın. Listede olmayan hiçbir hareketi ekleme:
${availableExercises.join(', ')}

2. Çıktıyı SADECE geçerli bir JSON formatında ver. Hiçbir açıklama veya markdown bloğu (```json gibi) ekleme. Doğrudan süslü parantezle başla ve bitir.
JSON yapısı tam olarak şu şekilde olmalıdır:
{
  "gunler": {
    "1": ["Egzersiz İsmi 1", "Egzersiz İsmi 2", "Egzersiz İsmi 3", "Egzersiz İsmi 4", "Egzersiz İsmi 5"],
    "2": ["Egzersiz İsmi A", "Egzersiz İsmi B", "Egzersiz İsmi C", "Egzersiz İsmi D", "Egzersiz İsmi E"],
    ...
  }
}
Burada anahtarlar gün numaraları ("1", "2", vb. - toplamda tam olarak $antrenmanGunleri adet gün olmalı) ve değerler yukarıdaki listeden seçilen egzersiz isimleridir.
''';

    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
      }
    });

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: body,
    );

    if (response.statusCode != 200) {
      throw Exception('Gemini API Hatası: ${response.statusCode} - ${response.body}');
    }

    final data = jsonDecode(response.body);
    if (data['candidates'] == null ||
        (data['candidates'] as List).isEmpty ||
        data['candidates'][0]['content'] == null ||
        data['candidates'][0]['content']['parts'] == null ||
        (data['candidates'][0]['content']['parts'] as List).isEmpty) {
      throw Exception('Gemini geçerli bir yanıt dönmedi. Güvenlik filtrelerine takılmış olabilir.');
    }
    final text = data['candidates'][0]['content']['parts'][0]['text'] as String;
    return _parseJsonResponse(text);
  }

  static Future<Map<String, dynamic>> generateDailyNutrition({
    required String apiKey,
    required Map<String, dynamic> userProfile,
    required String hedef,
    required int gunNo,
    required double targetCal,
    required double targetProt,
    required double targetCarb,
    required double targetFat,
    required List<Map<String, dynamic>> availableFoods,
  }) async {
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent?key=$apiKey',
    );

    final foodsListString = availableFoods
        .map((f) => '${f['isim']} (Kategori: ${f['kategori']}, 100g için; Kalori: ${f['kalori']} kcal, Protein: ${f['protein']}g, Karbonhidrat: ${f['karbonhidrat']}g, Yağ: ${f['yag']}g)')
        .join('\n');

    final prompt = '''
Sen profesyonel bir diyetisyensin. Sana verilen kullanıcı bilgilerine, hedeflerine ve günlük makro hedeflerine göre, kullanıcının $gunNo. günü için bir günlük beslenme planı hazırlayacaksın.
Kullanıcı Bilgileri:
- Cinsiyet: ${userProfile['cinsiyet'] ?? 'Erkek'}
- Kilo: ${userProfile['kilo'] ?? '75'} kg
- Boy: ${userProfile['boy'] ?? '175'} cm
- Yaş: ${userProfile['yas'] ?? '25'}
- Aktivite Seviyesi: ${userProfile['hareketSeviyesi'] ?? 'Orta Seviye'}
- Hedef: $hedef

Günlük Hedef Değerler (Toplam kalori miktarını kesinlikle AŞMAMALISIN, ancak hedefin en fazla 100 kcal altında kalabilirsin):
- Kalori: Kesinlikle ${targetCal.toInt()} kcal değerini aşmayacak, en az ise ${targetCal.toInt() - 100} kcal olacak (yani toplam kalori ${targetCal.toInt() - 100} ile ${targetCal.toInt()} kcal arasında olmak zorundadır).
- Protein: ${targetProt.toInt()} g (hata payı +/- %10)
- Karbonhidrat: ${targetCarb.toInt()} g (hata payı +/- %10)
- Yağ: ${targetFat.toInt()} g (hata payı +/- %10)

Kurallar:
1. Sadece aşağıda listelenen besinlerden seçerek programı oluşturmalısın. Listede olmayan hiçbir besini ekleme:
$foodsListString

2. Çıktıyı SADECE geçerli bir JSON formatında ver. Hiçbir açıklama veya markdown bloğu (```json gibi) ekleme. Doğrudan süslü parantezle başla ve bitir.
JSON yapısı tam olarak şu şekilde olmalıdır:
{
  "besinler": [
    {"isim": "Besin İsmi 1", "miktar": 150.0},
    {"isim": "Besin İsmi 2", "miktar": 100.0},
    {"isim": "Besin İsmi 3", "miktar": 30.0},
    {"isim": "Besin İsmi 4", "miktar": 200.0}
  ]
}
Burada "miktar" besinin gram cinsinden değeridir (sadece sayı). "isim" ise yukarıdaki listedeki besin adının birebir aynısı olmalıdır.

Önemli Matematiksel Kural ve Hesaplama Metodu:
Seçtiğin besinlerin miktarlarını (gramajlarını) öyle ayarlamalısın ki, 100g değerlerine oranlandığında toplam kalori miktarı kesinlikle hedeflenen ${targetCal.toInt()} kcal değerini geçmesin, fakat ${targetCal.toInt() - 100} kcal değerinden de az olmasın.
Örneğin:
Toplam Kalori = (Besin_1_Miktar * Besin_1_Kalori / 100) + (Besin_2_Miktar * Besin_2_Kalori / 100) + ...
Bu toplam değer kesinlikle ${targetCal.toInt() - 100} ile ${targetCal.toInt()} kcal aralığında olmalıdır. Matematiksel olarak bunu tek tek hesaplayarak kontrol et. Yanlış hesap yaparsan program hatalı olacaktır. Toplam kalori asla 3400 olan hedef için 4000 çıkmamalı, ya da hedeften çok uzak olmamalıdır.
''';

    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
      }
    });

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: body,
    );

    if (response.statusCode != 200) {
      throw Exception('Gemini API Hatası: ${response.statusCode} - ${response.body}');
    }

    final data = jsonDecode(response.body);
    if (data['candidates'] == null ||
        (data['candidates'] as List).isEmpty ||
        data['candidates'][0]['content'] == null ||
        data['candidates'][0]['content']['parts'] == null ||
        (data['candidates'][0]['content']['parts'] as List).isEmpty) {
      throw Exception('Gemini geçerli bir yanıt dönmedi. Güvenlik filtrelerine takılmış olabilir.');
    }
    final text = data['candidates'][0]['content']['parts'][0]['text'] as String;
    return _parseJsonResponse(text);
  }
}
