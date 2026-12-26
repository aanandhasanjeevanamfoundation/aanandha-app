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

  /// Reading counts after this long on the page and scrolling to the end.
  static const _minRead = Duration(minutes: 5);

  /// The reading was counted (or found already counted).
  var _counted = false;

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
                style: TextStyle(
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
      // Only time with the article on screen counts: not while the app is in
      // the background or another page is on top.
      final state = WidgetsBinding.instance.lifecycleState;
      final away =
          (state != null && state != AppLifecycleState.resumed) ||
          !(ModalRoute.of(context)?.isCurrent ?? true);
      if (away) return;
      setState(() {
        _seconds++;
        // Once the end has been reached it stays reached.
        if (_scroll.hasClients && _atEnd) _reachedEnd = true;
      });
      if (_seconds >= _minRead.inSeconds && _reachedEnd) {
        _timer?.cancel();
        _counted = true;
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

  /// What is still needed before the reading counts.
  Widget _readStatus() {
    final left = (_minRead.inSeconds - _seconds).clamp(0, _minRead.inSeconds);
    final clock = '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}';
    final text = _counted
        ? 'Reading completed'
        : left == 0
        ? 'Scroll to the end to complete'
        : _reachedEnd
        ? 'Keep reading: $clock left'
        : 'Read $clock more and scroll to the end';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(
              value: _counted ? 1 : _seconds.clamp(0, _minRead.inSeconds) / _minRead.inSeconds,
              minHeight: 5,
              color: AppColors.accent,
            ),
            const SizedBox(height: 6),
            Text(text, style: TextStyle(fontSize: 13, color: AppColors.muted)),
          ],
        ),
      ),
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
      bottomNavigationBar: _readStatus(),
      body: ListView(
        controller: _scroll,
        padding: const EdgeInsets.all(16),
        children: [
          ArticleImage(article: a, height: 320, radius: 16, whole: true),
          const SizedBox(height: 16),
          Text(
            a.title,
            style: TextStyle(
              fontFamily: AppFonts.heading,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${a.date}   •   ${a.readMin} min read',
            style: TextStyle(color: AppColors.muted, fontSize: 15),
          ),
          const SizedBox(height: 14),
          _listenCard(),
          const SizedBox(height: 14),
          Text(
            a.body,
            style: TextStyle(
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
                    foregroundColor: AppColors.accent,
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
