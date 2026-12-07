import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../widgets/app_text.dart';

import '../data/mock_data.dart';
import '../services/audio_service.dart';
import '../services/speech_service.dart';
import '../services/rewards_service.dart';
import '../services/saved_articles.dart';
import '../theme/app_theme.dart';
import '../widgets/article_image.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';

class ArticleDetailScreen extends StatefulWidget {
  const ArticleDetailScreen({super.key, required this.article});

  final Article article;

  @override
  State<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends State<ArticleDetailScreen> {
  bool get _saved => savedArticles.isSaved(widget.article.title);

  /// Reading counts after this long on the page and reaching the end.
  static const _minRead = Duration(seconds: 20);

  final _scroll = ScrollController();
  Timer? _timer;
  var _seconds = 0;
  var _reachedEnd = false;

  // Listen: the phone reads the article aloud.
  final _tts = SpeechService();
  var _speaking = false;
  var _rate = 0.5;
  static const _speeds = [('Slow', 0.35), ('Normal', 0.5), ('Fast', 0.65)];

  Future<void> _setUpSpeech() async {
    try {
      final ok = await _tts.isLanguageAvailable('en-IN');
      await _tts.setLanguage(ok == true ? 'en-IN' : 'en-US');
      await _tts.setSpeechRate(_rate);
      _tts.setCompletionHandler(() {
        if (mounted) setState(() => _speaking = false);
      });
      _tts.setCancelHandler(() {
        if (mounted) setState(() => _speaking = false);
      });
      _tts.setErrorHandler((_) {
        if (mounted) {
          setState(() => _speaking = false);
          showSnack(context, 'Audio is not available on this phone');
        }
      });
    } catch (_) {
      // The Listen button reports a problem when it is pressed.
    }
  }

  Future<void> _toggleListen() async {
    if (_speaking) {
      await _tts.stop();
      if (mounted) setState(() => _speaking = false);
      return;
    }
    // Quiet the meditation sound while the article is read.
    if (appAudio.playing) await appAudio.pause();
    final a = widget.article;
    await _tts.setSpeechRate(_rate);
    setState(() => _speaking = true);
    final result = await _tts.speak('${a.title}. ${a.body}');
    if (result != 1 && mounted) {
      setState(() => _speaking = false);
      showSnack(context, 'Audio is not available on this phone');
    }
  }

  Future<void> _setSpeed(double rate) async {
    setState(() => _rate = rate);
    // A new speed starts the reading again at that speed.
    if (_speaking) {
      await _tts.stop();
      await _toggleListen();
    }
  }

  Widget _listenCard() => SoftCard(
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: AppColors.green,
          child: IconButton(
            onPressed: _toggleListen,
            icon: Icon(
              _speaking ? Icons.stop : Icons.play_arrow,
              color: Colors.white,
              size: 30,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _speaking ? 'Listening...' : 'Listen to this article',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  for (final (label, rate) in _speeds)
                    ChoiceChip(
                      label: Text(label),
                      selected: _rate == rate,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => _setSpeed(rate),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );

  bool get _atEnd =>
      !_scroll.hasClients ||
      _scroll.position.pixels >= _scroll.position.maxScrollExtent - 48;

  @override
  void initState() {
    super.initState();
    _setUpSpeech();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _seconds++;
      // Once the end has been reached it stays reached.
      if (_atEnd) _reachedEnd = true;
      if (_seconds >= _minRead.inSeconds && _reachedEnd) {
        _timer?.cancel();
        final earned = appRewards.completeArticle(widget.article.title);
        if (!mounted) return;
        if (earned == null) {
          showSnack(
            context,
            'You already read this article. Read a new article for today.',
          );
        } else {
          showCoinSnack(context, 'Article read', earned);
        }
      }
    });
  }

  @override
  void dispose() {
    _tts.stop();
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _readNext() {
    final i = articles.indexOf(widget.article);
    final next = articles[(i + 1) % articles.length];
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => ArticleDetailScreen(article: next)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.article;
    return Scaffold(
      // No green bar: same plain title bar as the Articles list.
      appBar: plainAppBar(
        'Article Detail',
        actions: [
          IconButton(
            icon: Icon(_saved ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () {
              final saved = savedArticles.toggle(widget.article.title);
              setState(() {});
              showSnack(
                context,
                saved ? 'Article saved' : 'Removed from saved',
              );
            },
          ),
        ],
      ),
      body: ListView(
        controller: _scroll,
        padding: const EdgeInsets.all(16),
        children: [
          ArticleImage(article: a, height: 320, radius: 16, whole: true),
          const SizedBox(height: 16),
          Text(
            a.title,
            style: const TextStyle(
              fontFamily: AppFonts.heading,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${a.date}   •   ${a.readMin} min read',
            style: const TextStyle(color: AppColors.muted, fontSize: 15),
          ),
          const SizedBox(height: 14),
          _listenCard(),
          const SizedBox(height: 14),
          const Row(
            children: [
              BrandEmblem(size: 40),
              SizedBox(width: 10),
              Text(
                'Aanandha Sanjeevanam\nContent Team',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            a.body,
            style: const TextStyle(
              height: 1.6,
              fontSize: 15,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _toggleListen,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: AppColors.green,
                  ),
                  icon: Icon(_speaking ? Icons.stop : Icons.headphones),
                  label: Text(_speaking ? 'Stop' : 'Listen'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _readNext,
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  iconAlignment: IconAlignment.end,
                  label: const Text('Read Next'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
