import 'package:flutter/material.dart';
import '../../../modeller/egzersiz_modeli.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../widgetlar/insan_vucudu_widget.dart';

class EgzersizDetayEkrani extends StatelessWidget {
  final Egzersiz egzersiz;

  const EgzersizDetayEkrani({super.key, required this.egzersiz});

  String _htmlTemizle(String htmlMetni) {
    RegExp exp = RegExp(r"<[^>]*>", multiLine: true, caseSensitive: true);
    return htmlMetni.replaceAll(exp, '').trim();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(egzersiz.isim),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Kas Haritası Bölümü
            Container(
              height: 250,
              decoration: BoxDecoration(
                color: UygulamaRenkleri.yuzey,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: UygulamaRenkleri.birincil, width: 1),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: InsanVucuduWidget(kasEtkisi: egzersiz.kasEtkisi),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Nasıl Yapılır?',
              style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 22, color: UygulamaRenkleri.birincil),
            ),
            const SizedBox(height: 16),
            Text(
              _htmlTemizle(egzersiz.aciklama),
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
            const SizedBox(height: 24),
            Text(
              'Çalışan Kaslar',
              style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 22, color: UygulamaRenkleri.birincil),
            ),
            const SizedBox(height: 16),
            ...egzersiz.kasEtkisi.entries.map((e) {
              final oran = e.value;
              Color renk = Colors.yellow;
              if (oran >= 0.8) renk = Colors.red;
              else if (oran >= 0.5) renk = Colors.orange;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(color: renk, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${e.key}: %${(oran * 100).toInt()}',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
}
