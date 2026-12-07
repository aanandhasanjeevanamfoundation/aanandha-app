import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../widgets/app_text.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

/// The payments the member made for programs. They come from the server (so
/// they survive a re-install); when the server cannot be reached the ones
/// saved on this phone are shown.
class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
  ];

  List<PaymentEntry>? _list;
  var _offline = false;
  var _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final token = appAuth.token;
    try {
      if (token == null) throw ApiException('Please login again');
      final rows = await ApiService.getList('/payments/mine', token: token);
      final list = [
        for (final j in rows.cast<Map<String, dynamic>>())
          PaymentEntry(
            DateTime.tryParse('${j['createdAt']}')?.toLocal() ?? DateTime.now(),
            j['program'] as String? ?? '',
            // The server keeps the amount in paise.
            ((j['amount'] as num?)?.toInt() ?? 0) ~/ 100,
            j['paymentId'] as String? ?? '',
          ),
      ];
      if (!mounted) return;
      setState(() {
        _list = list;
        _offline = false;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _list = List.of(appRewards.payments);
        _offline = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _list ?? const <PaymentEntry>[];
    return Scaffold(
      // No green bar: the page colour with a dark green title.
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.greenDark,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        centerTitle: false,
        shape: const RoundedRectangleBorder(),
        title: const Text(
          'Payment History',
          style: TextStyle(
            fontFamily: AppFonts.heading,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppColors.greenDark,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: list.isEmpty ? _empty() : _items(list),
            ),
    );
  }

  Widget _empty() => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    children: [
      const SizedBox(height: 120),
      const Icon(Icons.receipt_long_outlined, size: 56, color: AppColors.muted),
      const SizedBox(height: 12),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Text(
          _offline
              ? 'Cannot reach the server.\nPull down to try again.'
              : 'No payments yet.\nYour program payments will appear here.',
          textAlign: TextAlign.center,
        ),
      ),
    ],
  );

  Widget _items(List<PaymentEntry> list) => ListView.separated(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(16),
    itemCount: list.length + (_offline ? 1 : 0),
    separatorBuilder: (_, _) => const SizedBox(height: 10),
    itemBuilder: (context, i) {
      if (_offline && i == 0) {
        return const Text(
          'Offline: showing payments saved on this phone.',
          style: TextStyle(fontSize: 13, color: AppColors.muted),
        );
      }
      final e = list[i - (_offline ? 1 : 0)];
      final d = e.time;
      return SoftCard(
        child: Row(
          children: [
            const Icon(Icons.receipt_long, color: AppColors.green),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.program,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${d.day} ${_months[d.month - 1]} ${d.year}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                  if (e.paymentId.isNotEmpty)
                    Text(
                      'ID: ${e.paymentId}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                ],
              ),
            ),
            Text(
              '₹${e.amount}',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.greenDark,
              ),
            ),
          ],
        ),
      );
    },
  );
}
