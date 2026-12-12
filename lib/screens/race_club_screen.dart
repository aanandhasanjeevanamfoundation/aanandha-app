import 'package:flutter/material.dart' as m show Text;
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';

/// The Race Club: the members ranked by coins, coins can be gifted to another
/// member, and the race starts from the button at the bottom. The server holds
/// the gifts and checks their limits.
class RaceClubScreen extends StatefulWidget {
  const RaceClubScreen({super.key, required this.onStart});

  /// Starts the race.
  final VoidCallback onStart;

  @override
  State<RaceClubScreen> createState() => _RaceClubScreenState();
}

class _RaceClubScreenState extends State<RaceClubScreen> {
  Map<String, dynamic>? _club;
  String? _error;
  var _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (appAuth.token == null) {
      setState(() => _error = 'Login to join the Race Club');
      return;
    }
    try {
      final r = await ApiService.postJson('/club', {
        'base': appRewards.ownCoins,
      }, token: appAuth.token);
      _show(r);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not reach the server');
    }
  }

  void _show(Map<String, dynamic> club) {
    appRewards.applyClubNet((club['net'] as num).toInt());
    if (!mounted) return;
    setState(() {
      _club = club;
      _error = null;
    });
  }

  Future<void> _gift(Map<String, dynamic> member) async {
    final coins = await showDialog<int>(
      context: context,
      builder: (_) => _GiftDialog(name: member['name'] as String),
    );
    if (coins == null || !mounted) return;
    setState(() => _sending = true);
    String message;
    try {
      final r = await ApiService.postJson('/club/gift', {
        'base': appRewards.ownCoins,
        'to': member['id'],
        'coins': coins,
      }, token: appAuth.token);
      _show(r);
      message = 'Coins sent';
    } on ApiException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Could not reach the server';
    }
    if (!mounted) return;
    setState(() => _sending = false);
    showSnack(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final club = _club;
    return Scaffold(
      appBar: plainAppBar('Race Club'),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: widget.onStart,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.greenDark,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(50),
            ),
            icon: const Icon(Icons.directions_run_rounded),
            label: const Text('Start Race'),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(14),
          children: [
            if (club == null)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(
                  child: _error == null
                      ? const CircularProgressIndicator()
                      : Text(_error!, textAlign: TextAlign.center),
                ),
              )
            else ...[
              _balance(club),
              const SizedBox(height: 14),
              for (final (i, member) in (club['members'] as List).indexed) ...[
                _row(i + 1, member as Map<String, dynamic>, club),
                const SizedBox(height: 8),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _balance(Map<String, dynamic> club) => SoftCard(
    child: Row(
      children: [
        const Icon(
          Icons.monetization_on_rounded,
          size: 40,
          color: Color(0xFFE9A800),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Coins in the club',
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              Text(
                '${club['coins']}',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              Text(
                trWith(
                  'You can send {} more coins today',
                  '${club['leftToday']}',
                ),
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _row(
    int rank,
    Map<String, dynamic> member,
    Map<String, dynamic> club,
  ) {
    final mine = member['id'] == club['me'];
    final canSend =
        !_sending &&
        (club['coins'] as int) > 0 &&
        (club['leftToday'] as int) > 0;
    final style = TextStyle(
      fontWeight: mine ? FontWeight.w800 : FontWeight.w600,
      color: mine ? AppColors.accentDark : AppColors.text,
    );
    return SoftCard(
      child: Row(
        children: [
          SizedBox(width: 34, child: m.Text('$rank', style: style)),
          Expanded(
            // A name is not translated.
            child: mine
                ? Text('You', style: style)
                : m.Text(member['name'] as String, style: style),
          ),
          m.Text('${member['coins']}', style: style),
          const SizedBox(width: 4),
          const Icon(
            Icons.monetization_on_rounded,
            size: 18,
            color: Color(0xFFE9A800),
          ),
          SizedBox(
            width: 48,
            height: 40,
            child: mine
                ? null
                : IconButton(
                    tooltip: tr('Send coins'),
                    onPressed: canSend ? () => _gift(member) : null,
                    icon: const Icon(Icons.card_giftcard_rounded),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Asks how many coins to give; closes with that number.
class _GiftDialog extends StatefulWidget {
  const _GiftDialog({required this.name});

  final String name;

  @override
  State<_GiftDialog> createState() => _GiftDialogState();
}

class _GiftDialogState extends State<_GiftDialog> {
  final _coins = TextEditingController();

  @override
  void dispose() {
    _coins.dispose();
    super.dispose();
  }

  void _send() {
    final coins = int.tryParse(_coins.text);
    if (coins != null && coins > 0) Navigator.pop(context, coins);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: m.Text(widget.name),
      content: TextField(
        controller: _coins,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        decoration: InputDecoration(labelText: tr('Coins to send')),
        onSubmitted: (_) => _send(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _send, child: const Text('Send')),
      ],
    );
  }
}
