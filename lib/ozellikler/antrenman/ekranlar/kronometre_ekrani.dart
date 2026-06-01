import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../cekirdek/tema/uygulama_renkleri.dart';
import '../../../cekirdek/tema/glass_kart.dart';

class KronometreEkrani extends StatefulWidget {
  const KronometreEkrani({super.key});

  @override
  State<KronometreEkrani> createState() => _KronometreEkraniState();
}

class _KronometreEkraniState extends State<KronometreEkrani> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // --- KRONOMETRE DEĞİŞKENLERİ ---
  Timer? _stopwatchTimer;
  bool _stopwatchCalisiyor = false;
  Duration _stopwatchElapsed = Duration.zero;
  DateTime? _stopwatchStartTime;
  final List<Duration> _turlar = [];

  // --- GERİ SAYIM DEĞİŞKENLERİ ---
  Timer? _countdownTimer;
  bool _countdownCalisiyor = false;
  Duration _countdownTarget = Duration.zero;
  Duration _countdownRemaining = Duration.zero;
  DateTime? _countdownEndTime;
  
  // Geri sayım ayar değişkenleri
  int _ayarSaat = 0;
  int _ayarDakika = 1;
  int _ayarSaniye = 30;

  // Visual warning flash trigger
  bool _timerFinished = false;
  Timer? _flashTimer;
  bool _flashColorState = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {});
      HapticFeedback.selectionClick();
    });
  }

  @override
  void dispose() {
    _stopwatchTimer?.cancel();
    _countdownTimer?.cancel();
    _flashTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  // --- KRONOMETRE METOTLARI ---
  void _stopwatchBaslatDuraklat() {
    HapticFeedback.mediumImpact();
    if (_stopwatchCalisiyor) {
      // Duraklat
      _stopwatchTimer?.cancel();
      setState(() {
        _stopwatchCalisiyor = false;
      });
    } else {
      // Başlat
      _stopwatchStartTime = DateTime.now().subtract(_stopwatchElapsed);
      _stopwatchTimer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
        if (_stopwatchStartTime != null) {
          setState(() {
            _stopwatchElapsed = DateTime.now().difference(_stopwatchStartTime!);
          });
        }
      });
      setState(() {
        _stopwatchCalisiyor = true;
      });
    }
  }

  void _stopwatchSifirla() {
    HapticFeedback.mediumImpact();
    _stopwatchTimer?.cancel();
    setState(() {
      _stopwatchCalisiyor = false;
      _stopwatchElapsed = Duration.zero;
      _stopwatchStartTime = null;
      _turlar.clear();
    });
  }

  void _stopwatchTurEkle() {
    if (_stopwatchElapsed == Duration.zero) return;
    HapticFeedback.lightImpact();
    setState(() {
      _turlar.insert(0, _stopwatchElapsed);
    });
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final mins = d.inMinutes % 60;
    final secs = d.inSeconds % 60;
    final centis = (d.inMilliseconds % 1000) ~/ 10;

    final minsStr = mins.toString().padLeft(2, '0');
    final secsStr = secs.toString().padLeft(2, '0');
    final centisStr = centis.toString().padLeft(2, '0');

    if (hours > 0) {
      final hoursStr = hours.toString().padLeft(2, '0');
      return '$hoursStr:$minsStr:$secsStr.$centisStr';
    }
    return '$minsStr:$secsStr.$centisStr';
  }

  // --- GERİ SAYIM METOTLARI ---
  void _countdownBaslatDuraklat() {
    HapticFeedback.mediumImpact();
    if (_countdownCalisiyor) {
      // Duraklat
      _countdownTimer?.cancel();
      setState(() {
        _countdownCalisiyor = false;
      });
    } else {
      // Başlat
      if (!_countdownCalisiyor && _countdownRemaining == Duration.zero) {
        // Sıfırdan başlama veya yeni hedef
        _countdownTarget = Duration(hours: _ayarSaat, minutes: _ayarDakika, seconds: _ayarSaniye);
        _countdownRemaining = _countdownTarget;
      }

      if (_countdownRemaining == Duration.zero) return;

      _countdownEndTime = DateTime.now().add(_countdownRemaining);
      _countdownTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
        if (_countdownEndTime != null) {
          final diff = _countdownEndTime!.difference(DateTime.now());
          if (diff <= Duration.zero) {
            timer.cancel();
            _countdownBitti();
          } else {
            setState(() {
              _countdownRemaining = diff;
            });
          }
        }
      });

      setState(() {
        _countdownCalisiyor = true;
        _timerFinished = false;
      });
    }
  }

  void _countdownSifirla() {
    HapticFeedback.mediumImpact();
    _countdownTimer?.cancel();
    _flashTimer?.cancel();
    setState(() {
      _countdownCalisiyor = false;
      _countdownRemaining = Duration.zero;
      _countdownEndTime = null;
      _timerFinished = false;
    });
  }

  void _countdownBitti() {
    setState(() {
      _countdownCalisiyor = false;
      _countdownRemaining = Duration.zero;
      _countdownEndTime = null;
      _timerFinished = true;
    });

    // Tetikleyici Haptic Titreşim Ritmi
    _vibrateRhythm();

    // Görsel Flaş Animasyonu (5 saniye boyunca)
    int count = 0;
    _flashTimer = Timer.periodic(const Duration(milliseconds: 250), (timer) {
      setState(() {
        _flashColorState = !_flashColorState;
      });
      count++;
      if (count >= 20 || !_timerFinished) {
        timer.cancel();
        setState(() {
          _timerFinished = false;
        });
      }
    });
  }

  Future<void> _vibrateRhythm() async {
    for (int i = 0; i < 5; i++) {
      if (!_timerFinished) break;
      await HapticFeedback.vibrate();
      await Future.delayed(const Duration(milliseconds: 150));
      if (!_timerFinished) break;
      await HapticFeedback.vibrate();
      await Future.delayed(const Duration(milliseconds: 400));
    }
  }

  void _sureyiEkle(Duration d) {
    setState(() {
      int totalSeconds = _ayarSaat * 3600 + _ayarDakika * 60 + _ayarSaniye + d.inSeconds;
      if (totalSeconds < 0) totalSeconds = 0;
      
      _ayarSaat = totalSeconds ~/ 3600;
      _ayarDakika = (totalSeconds % 3600) ~/ 60;
      _ayarSaniye = totalSeconds % 60;

      if (_ayarSaat > 23) _ayarSaat = 23;
    });
  }

  // --- ARAYÜZ BİLEŞENLERİ ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          _tabController.index == 0 ? 'Kronometre' : 'Geri Sayım Sayacı',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: UygulamaRenkleri.birincil),
          onPressed: () {
            HapticFeedback.lightImpact();
            Navigator.pop(context);
          },
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              UygulamaRenkleri.arkaPlanDegradeBasla,
              UygulamaRenkleri.arkaPlanDegradeBitir,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 12),
              // Premium Özel Tab Bar
              _ozelTabBar(),
              const SizedBox(height: 16),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _kronometreArayuzu(),
                    _geriSayimArayuzu(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ozelTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _tabController.animateTo(0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: _tabController.index == 0
                      ? UygulamaRenkleri.birincil.withValues(alpha: 0.15)
                      : Colors.transparent,
                ),
                alignment: Alignment.center,
                child: Text(
                  'Kronometre',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _tabController.index == 0 ? UygulamaRenkleri.birincil : Colors.white60,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => _tabController.animateTo(1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: _tabController.index == 1
                      ? UygulamaRenkleri.vurgu.withValues(alpha: 0.15)
                      : Colors.transparent,
                ),
                alignment: Alignment.center,
                child: Text(
                  'Geri Sayım',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _tabController.index == 1 ? UygulamaRenkleri.vurgu : Colors.white60,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- KRONOMETRE ARAYÜZÜ ---
  Widget _kronometreArayuzu() {
    // Dairesel ilerleme halkası için saniyeyi hesapla (0-60)
    final saniyeProgress = (_stopwatchElapsed.inMilliseconds % 60000) / 60000.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        children: [
          const SizedBox(height: 20),
          // Circular Progress Dial
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 240,
                  height: 240,
                  child: CustomPaint(
                    painter: TimerRingPainter(
                      progress: saniyeProgress,
                      color: UygulamaRenkleri.birincil,
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _stopwatchElapsed.inHours > 0 ? 'SAAT' : 'DAKİKA / SANİYE',
                      style: const TextStyle(fontSize: 11, letterSpacing: 1.5, color: Colors.white30),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatDuration(_stopwatchElapsed),
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'TUR: ${_turlar.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white54,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          // Butonlar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Sol Buton: Sıfırla veya Tur
              _yuvarlakButon(
                ikon: _stopwatchCalisiyor ? Icons.flag_outlined : Icons.refresh_rounded,
                baslik: _stopwatchCalisiyor ? 'Tur' : 'Sıfırla',
                renk: Colors.white38,
                onPressed: _stopwatchCalisiyor ? _stopwatchTurEkle : _stopwatchSifirla,
                pasif: _stopwatchElapsed == Duration.zero,
              ),
              // Sağ Buton: Başlat / Duraklat
              _yuvarlakButon(
                ikon: _stopwatchCalisiyor ? Icons.pause_rounded : Icons.play_arrow_rounded,
                baslik: _stopwatchCalisiyor ? 'Duraklat' : 'Başlat',
                renk: _stopwatchCalisiyor ? UygulamaRenkleri.hata : UygulamaRenkleri.birincil,
                onPressed: _stopwatchBaslatDuraklat,
                buyuk: true,
              ),
            ],
          ),
          const SizedBox(height: 30),
          // Tur Listesi Başlığı
          if (_turlar.isNotEmpty)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Kaydedilen Turlar',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white70),
              ),
            ),
          const SizedBox(height: 10),
          // Tur Listesi
          Expanded(
            child: _turlar.isEmpty
                ? Center(
                    child: Text(
                      'Tur kaydetmek için kronometre\nçalışırken "Tur" butonuna basın.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.25), fontSize: 13),
                    ),
                  )
                : _turListesiArayuzu(),
          ),
        ],
      ),
    );
  }

  Widget _turListesiArayuzu() {
    // En hızlı ve en yavaş turların indekslerini bul (En az 2 tur varsa renklendir)
    int enHizliIndex = -1;
    int enYavasIndex = -1;

    if (_turlar.length >= 2) {
      Duration minDuration = const Duration(days: 99);
      Duration maxDuration = Duration.zero;

      for (int i = 0; i < _turlar.length; i++) {
        // Tur süresini hesapla (kümülatif fark olarak değil, o turun kendi süresi)
        final Duration turSuresi = i == _turlar.length - 1
            ? _turlar[i]
            : _turlar[i] - _turlar[i + 1];

        if (turSuresi < minDuration) {
          minDuration = turSuresi;
          enHizliIndex = i;
        }
        if (turSuresi > maxDuration) {
          maxDuration = turSuresi;
          enYavasIndex = i;
        }
      }
    }

    return ListView.builder(
      itemCount: _turlar.length,
      padding: const EdgeInsets.only(bottom: 24),
      itemBuilder: (context, index) {
        final turSayisi = _turlar.length - index;
        final kumeSuresi = _turlar[index];
        final tekilTurSuresi = index == _turlar.length - 1
            ? _turlar[index]
            : _turlar[index] - _turlar[index + 1];

        Color textRenk = Colors.white;
        String etiket = '';
        if (index == enHizliIndex) {
          textRenk = UygulamaRenkleri.birincil;
          etiket = ' (En Hızlı)';
        } else if (index == enYavasIndex) {
          textRenk = UygulamaRenkleri.hata;
          etiket = ' (En Yavaş)';
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.02),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tur $turSayisi$etiket',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: textRenk.withValues(alpha: 0.8),
                  fontSize: 14,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatDuration(tekilTurSuresi),
                    style: TextStyle(
                      fontFeatures: const [FontFeature.tabularFigures()],
                      fontWeight: FontWeight.bold,
                      color: textRenk,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Kümülatif: ${_formatDuration(kumeSuresi)}',
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                      color: Colors.white30,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // --- GERİ SAYIM ARAYÜZÜ ---
  Widget _geriSayimArayuzu() {
    final hedefSaniye = _countdownTarget.inSeconds;
    final kalanSaniye = _countdownRemaining.inSeconds;
    
    // Geri sayım halkasının yüzdesi
    double progress = 1.0;
    if (hedefSaniye > 0) {
      progress = kalanSaniye / hedefSaniye.toDouble();
    } else if (!_countdownCalisiyor && _countdownRemaining == Duration.zero) {
      progress = 1.0;
    }

    final ayarlanmisDuration = Duration(hours: _ayarSaat, minutes: _ayarDakika, seconds: _ayarSaniye);
    final aktifGostergeSuresi = _countdownCalisiyor || _countdownRemaining > Duration.zero 
        ? _countdownRemaining 
        : ayarlanmisDuration;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 10),
            // Dial veya Ayar Ekranı
            _countdownCalisiyor || _countdownRemaining > Duration.zero
                ? _geriSayimAktifArayuzu(progress, aktifGostergeSuresi)
                : _geriSayimAyarArayuzu(),

            const SizedBox(height: 32),
            // Butonlar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Sol Buton: Sıfırla
                _yuvarlakButon(
                  ikon: Icons.replay_rounded,
                  baslik: 'Sıfırla',
                  renk: Colors.white38,
                  onPressed: _countdownSifirla,
                  pasif: !_countdownCalisiyor && _countdownRemaining == Duration.zero,
                ),
                // Sağ Buton: Başlat / Duraklat
                _yuvarlakButon(
                  ikon: _countdownCalisiyor ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  baslik: _countdownCalisiyor ? 'Duraklat' : 'Başlat',
                  renk: _countdownCalisiyor ? UygulamaRenkleri.hata : UygulamaRenkleri.vurgu,
                  onPressed: _countdownBaslatDuraklat,
                  buyuk: true,
                  pasif: !_countdownCalisiyor && ayarlanmisDuration == Duration.zero,
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _geriSayimAktifArayuzu(double progress, Duration remaining) {
    final hours = remaining.inHours;
    final minutes = remaining.inMinutes % 60;
    final seconds = remaining.inSeconds % 60;

    final hoursStr = hours.toString().padLeft(2, '0');
    final minutesStr = minutes.toString().padLeft(2, '0');
    final secondsStr = seconds.toString().padLeft(2, '0');

    // Finished warning color pulsing
    Color ringColor = UygulamaRenkleri.vurgu;
    if (_timerFinished) {
      ringColor = _flashColorState ? UygulamaRenkleri.hata : Colors.transparent;
    }

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 240,
              height: 240,
              child: CustomPaint(
                painter: TimerRingPainter(
                  progress: _timerFinished ? 1.0 : progress,
                  color: ringColor,
                ),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _timerFinished ? 'ANTRENMAN' : 'KALAN SÜRE',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.5,
                    color: _timerFinished ? UygulamaRenkleri.hata : Colors.white30,
                    fontWeight: _timerFinished ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _timerFinished 
                      ? 'SÜRE DOLDU!' 
                      : (hours > 0 ? '$hoursStr:$minutesStr:$secondsStr' : '$minutesStr:$secondsStr'),
                  style: TextStyle(
                    fontSize: _timerFinished ? 26 : 38,
                    fontWeight: FontWeight.bold,
                    color: _timerFinished ? UygulamaRenkleri.hata : Colors.white,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (_timerFinished) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      _countdownSifirla();
                    },
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                    label: const Text('Tamamla'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                      backgroundColor: Colors.white.withValues(alpha: 0.05),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  Text(
                    'HEDEF: ${hedefYazisi()}',
                    style: const TextStyle(fontSize: 11, color: Colors.white30),
                  ),
                ]
              ],
            ),
          ],
        ),
      ),
    );
  }

  String hedefYazisi() {
    final h = _countdownTarget.inHours;
    final m = _countdownTarget.inMinutes % 60;
    final s = _countdownTarget.inSeconds % 60;
    
    final hStr = h.toString().padLeft(2, '0');
    final mStr = m.toString().padLeft(2, '0');
    final sStr = s.toString().padLeft(2, '0');

    if (h > 0) return '$hStr:$mStr:$sStr';
    return '$mStr:$sStr';
  }

  Widget _geriSayimAyarArayuzu() {
    return Column(
      children: [
        const SizedBox(height: 10),
        const Text(
          'SÜREYİ AYARLA',
          style: TextStyle(fontSize: 12, letterSpacing: 1.5, color: Colors.white30, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        // Tekerlek Ayarlayıcı
        GlassKart(
          borderRadius: 20,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          borderColor: Colors.white.withValues(alpha: 0.04),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _spinnerColumn('SAAT', _ayarSaat, 23, (val) => setState(() => _ayarSaat = val)),
              const Text(':', style: TextStyle(color: Colors.white30, fontSize: 32, fontWeight: FontWeight.bold)),
              _spinnerColumn('DAKİKA', _ayarDakika, 59, (val) => setState(() => _ayarDakika = val)),
              const Text(':', style: TextStyle(color: Colors.white30, fontSize: 32, fontWeight: FontWeight.bold)),
              _spinnerColumn('SANİYE', _ayarSaniye, 59, (val) => setState(() => _ayarSaniye = val)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // Hızlı Süre Ekleme Butonları
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Hızlı Süre Ekle',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white54),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _hizliEkleButonu('+30 sn', const Duration(seconds: 30)),
            _hizliEkleButonu('+1 dk', const Duration(minutes: 1)),
            _hizliEkleButonu('+2 dk', const Duration(minutes: 2)),
            _hizliEkleButonu('+5 dk', const Duration(minutes: 5)),
            _hizliEkleButonu('+10 dk', const Duration(minutes: 10)),
            _hizliEkleButonu('-30 sn', const Duration(seconds: -30)),
          ],
        ),
      ],
    );
  }

  Widget _spinnerColumn(String label, int value, int max, ValueChanged<int> onChanged) {
    return Column(
      children: [
        IconButton(
          icon: const Icon(Icons.keyboard_arrow_up_rounded, color: Colors.white60),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: () {
            HapticFeedback.lightImpact();
            onChanged((value + 1) % (max + 1));
          },
        ),
        const SizedBox(height: 6),
        Container(
          width: 58,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: Text(
            value.toString().padLeft(2, '0'),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ),
        const SizedBox(height: 6),
        IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white60),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: () {
            HapticFeedback.lightImpact();
            onChanged((value - 1 + max + 1) % (max + 1));
          },
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white30, fontSize: 9, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _hizliEkleButonu(String baslik, Duration duration) {
    final isNegative = duration.inSeconds < 0;
    return OutlinedButton(
      onPressed: () {
        HapticFeedback.lightImpact();
        _sureyiEkle(duration);
      },
      style: OutlinedButton.styleFrom(
        foregroundColor: isNegative ? UygulamaRenkleri.hata : UygulamaRenkleri.vurgu,
        side: BorderSide(color: (isNegative ? UygulamaRenkleri.hata : UygulamaRenkleri.vurgu).withValues(alpha: 0.25)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
      child: Text(baslik, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
    );
  }

  // --- ORTAK YUVARLAK BUTON WIDGETI ---
  Widget _yuvarlakButon({
    required IconData ikon,
    required String baslik,
    required Color renk,
    required VoidCallback onPressed,
    bool buyuk = false,
    bool pasif = false,
  }) {
    final double size = buyuk ? 76.0 : 60.0;
    final double iconSize = buyuk ? 36.0 : 26.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: pasif ? null : onPressed,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: pasif 
                  ? Colors.white.withValues(alpha: 0.02)
                  : renk.withValues(alpha: buyuk ? 0.18 : 0.08),
              border: Border.all(
                color: pasif
                    ? Colors.white.withValues(alpha: 0.04)
                    : renk.withValues(alpha: 0.35),
                width: 1.5,
              ),
              boxShadow: pasif
                  ? []
                  : [
                      BoxShadow(
                        color: renk.withValues(alpha: 0.15),
                        blurRadius: 10,
                        spreadRadius: 1,
                      )
                    ],
            ),
            child: Icon(
              ikon,
              size: iconSize,
              color: pasif ? Colors.white24 : renk,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          baslik,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: pasif ? Colors.white24 : Colors.white60,
          ),
        ),
      ],
    );
  }
}

// --- DAİRESEL SAYAÇ ÇİZİCİ (CUSTOM PAINTER) ---
class TimerRingPainter extends CustomPainter {
  final double progress;
  final Color color;

  TimerRingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;

    // Arka plan gri halkası
    final trackPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8;
    canvas.drawCircle(center, radius, trackPaint);

    // Aktif ilerleme halkası
    final activePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    // Neon parlama (Glow) efekti (Sadece renk şeffaf değilse)
    if (color != Colors.transparent) {
      final glowPaint = Paint()
        ..color = color.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round
        ..imageFilter = ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6);

      final rect = Rect.fromCircle(center: center, radius: radius);
      final startAngle = -pi / 2;
      final sweepAngle = 2 * pi * progress;

      canvas.drawArc(rect, startAngle, sweepAngle, false, glowPaint);
      canvas.drawArc(rect, startAngle, sweepAngle, false, activePaint);
    }
  }

  @override
  bool shouldRepaint(covariant TimerRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
