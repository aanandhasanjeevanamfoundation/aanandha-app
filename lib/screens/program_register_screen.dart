import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../data/mock_data.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/error_log_service.dart';
import '../services/profile_service.dart';
import '../services/rewards_service.dart';
import '../theme/app_theme.dart';
import '../widgets/program_image.dart';
import '../widgets/ui.dart';

/// Program registration in three steps: your details, review and pay
/// (Razorpay), done. The program is registered only after the payment has
/// been verified by the server.
class ProgramRegisterScreen extends StatefulWidget {
  const ProgramRegisterScreen({super.key, required this.program});

  final ProgramItem program;

  @override
  State<ProgramRegisterScreen> createState() => _ProgramRegisterScreenState();
}

class _ProgramRegisterScreenState extends State<ProgramRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: appProfile.fullName);
  late final _phone = TextEditingController(text: appProfile.phone);
  late final _email = TextEditingController(text: appProfile.email);

  late final Razorpay _razorpay;
  String? _orderId;
  String? _paymentId;
  var _step = 0; // 0 details, 1 pay, 2 done
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay()
      ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaid)
      ..on(Razorpay.EVENT_PAYMENT_ERROR, _onFailed)
      ..on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});
  }

  @override
  void dispose() {
    _razorpay.clear();
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  void _toDetails() => setState(() => _step = 0);

  void _toPay() {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _step = 1);
  }

  /// Asks the server for an order, then opens the Razorpay checkout.
  Future<void> _pay() async {
    setState(() => _busy = true);
    try {
      final order = await ApiService.postJson('/payments/order', {
        'program': widget.program.title,
      }, token: appAuth.token);
      _orderId = order['orderId'] as String;
      if (order['testMode'] == true) {
        // The server is in test mode: nothing is charged.
        await _onPaid(
          PaymentSuccessResponse(
            'test_pay_${_orderId!}',
            _orderId,
            'test',
            null,
          ),
        );
        return;
      }
      _razorpay.open({
        'key': order['keyId'],
        'amount': order['amount'],
        'currency': order['currency'],
        'order_id': _orderId,
        'name': 'Aanandha Sanjeevanam',
        'description': widget.program.title,
        'prefill': {'contact': _phone.text.trim(), 'email': _email.text.trim()},
        'theme': {'color': '#05600F'},
      });
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _onPaid(PaymentSuccessResponse r) async {
    try {
      await ApiService.postJson('/payments/verify', {
        'orderId': r.orderId ?? _orderId,
        'paymentId': r.paymentId,
        'signature': r.signature,
      }, token: appAuth.token);
      appRewards.register(widget.program.title);
      appRewards.addPayment(
        widget.program.title,
        widget.program.price,
        r.paymentId ?? '',
      );
      _paymentId = r.paymentId;
      if (mounted) setState(() => _step = 2);
    } on ApiException catch (e) {
      // Money may have been taken: keep the id so support can find it.
      appErrorLog.add(
        'Payment',
        'Verify failed for ${r.paymentId}: ${e.message}',
      );
      if (mounted) {
        showSnack(
          context,
          'Payment received but not confirmed yet. Contact support with '
          'payment id ${r.paymentId}.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _onFailed(PaymentFailureResponse r) {
    if (!mounted) return;
    setState(() => _busy = false);
    showSnack(context, r.message ?? 'Payment was not completed');
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Register for Program'),
        // No green bar on this screen: it blends with the page background.
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.greenDark,
        titleTextStyle: const TextStyle(
          fontFamily: AppFonts.heading,
          fontSize: 20,
          color: AppColors.greenDark,
        ),
        shape: const RoundedRectangleBorder(),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _steps(),
          const SizedBox(height: 18),
          _programCard(),
          const SizedBox(height: 18),
          if (_step == 0) _detailsStep(),
          if (_step == 1) _payStep(),
          if (_step == 2) _doneStep(),
        ],
      ),
    );
  }

  // ---- Pieces ---------------------------------------------------------------

  Widget _steps() {
    Widget dot(int i, String label) {
      final done = _step > i;
      final active = _step == i;
      return Column(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: (done || active)
                ? AppColors.green
                : AppColors.border,
            child: done
                ? const Icon(LucideIcons.check, color: Colors.white, size: 18)
                : Text(
                    '${i + 1}',
                    style: TextStyle(
                      color: active ? Colors.white : AppColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active ? AppColors.green : AppColors.muted,
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        dot(0, 'Details'),
        const Expanded(child: Divider(indent: 8, endIndent: 8)),
        dot(1, 'Payment'),
        const Expanded(child: Divider(indent: 8, endIndent: 8)),
        dot(2, 'Done'),
      ],
    );
  }

  Widget _programCard() {
    final p = widget.program;
    return SoftCard(
      child: Row(
        children: [
          ProgramImage(
            program: p,
            width: 72,
            height: 72,
            radius: 14,
            iconSize: 30,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.title,
                  style: const TextStyle(
                    fontFamily: AppFonts.heading,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${p.weeks} Weeks  |  ${p.level}',
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
          Text(
            '₹${p.price}',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.green,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailsStep() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your Details',
            style: TextStyle(
              fontFamily: AppFonts.heading,
              fontSize: 18,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _name,
            validator: _required,
            decoration: InputDecoration(labelText: tr('Full Name *')),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            validator: (v) => RegExp(r'^\d{10}$').hasMatch(v ?? '')
                ? null
                : 'Enter a 10 digit WhatsApp number',
            decoration: InputDecoration(
              labelText: tr('WhatsApp Number *'),
              prefixText: '+91 ',
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            validator: (v) =>
                (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
            decoration: InputDecoration(labelText: tr('Email *')),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _toPay,
            child: const Text('Continue to Payment'),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: bold ? 17 : 15,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: bold ? AppColors.text : AppColors.muted,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 20 : 15,
            fontWeight: FontWeight.w800,
            color: bold ? AppColors.green : AppColors.text,
          ),
        ),
      ],
    ),
  );

  Widget _payStep() {
    final p = widget.program;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Review & Pay',
          style: TextStyle(
            fontFamily: AppFonts.heading,
            fontSize: 18,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 12),
        SoftCard(
          child: Column(
            children: [
              _row('Name', _name.text.trim()),
              _row('WhatsApp', '+91 ${_phone.text.trim()}'),
              _row('Email', _email.text.trim()),
              const Divider(height: 24),
              _row('Program', p.title),
              _row('Duration', '${p.weeks} Weeks'),
              _row('Program fee', '₹${p.price}'),
              const Divider(height: 24),
              _row('Total to pay', '₹${p.price}', bold: true),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Row(
          children: [
            Icon(LucideIcons.lock, size: 18, color: AppColors.muted),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                'Secure payment by Razorpay: UPI, cards, net banking.',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _busy ? null : _pay,
          child: Text(
            _busy ? 'Please wait...' : 'Pay ₹${widget.program.price}',
          ),
        ),
        TextButton(
          onPressed: _busy ? null : _toDetails,
          child: const Text('Back to details'),
        ),
      ],
    );
  }

  Widget _doneStep() {
    return Column(
      children: [
        const SizedBox(height: 8),
        const CircleAvatar(
          radius: 38,
          backgroundColor: AppColors.green,
          child: Icon(LucideIcons.check, color: Colors.white, size: 44),
        ),
        const SizedBox(height: 14),
        const Text(
          'Registration Successful',
          style: TextStyle(
            fontFamily: AppFonts.heading,
            fontSize: 22,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'You are registered for ${widget.program.title}.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, fontSize: 15),
        ),
        const SizedBox(height: 16),
        SoftCard(
          child: Column(
            children: [
              _row('Amount paid', '₹${widget.program.price}'),
              if (_paymentId != null) _row('Payment ID', _paymentId!),
            ],
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
