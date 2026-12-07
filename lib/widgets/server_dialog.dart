import 'package:flutter/material.dart' hide Text;

import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';

/// Lets the member type the address of the server (the PC that runs the
/// backend), test it, and save it. Returns true when a new address was saved.
Future<bool> showServerDialog(BuildContext context) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => const _ServerDialog(),
  );
  return saved ?? false;
}

class _ServerDialog extends StatefulWidget {
  const _ServerDialog();

  @override
  State<_ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends State<_ServerDialog> {
  late final TextEditingController _field;
  bool _testing = false;
  bool? _ok; // null = not tested yet

  @override
  void initState() {
    super.initState();
    // Show the address in use without "http://" and "/api".
    final uri = Uri.tryParse(ApiService.baseUrl);
    _field = TextEditingController(
      text: uri == null ? '' : '${uri.host}:${uri.port}',
    );
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _ok = null;
    });
    final ok = await ApiService.ping(_field.text);
    if (!mounted) return;
    setState(() {
      _testing = false;
      _ok = ok;
    });
  }

  Future<void> _save() async {
    await ApiService.setServer(_field.text);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Server address'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'The PC address on your Wi-Fi, for example 192.168.31.6',
            style: TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _field,
            keyboardType: TextInputType.url,
            autocorrect: false,
            onChanged: (_) => setState(() => _ok = null),
            decoration: const InputDecoration(hintText: '192.168.31.6:3000'),
          ),
          const SizedBox(height: 10),
          if (_testing)
            const Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 10),
                Text('Checking...'),
              ],
            )
          else if (_ok != null)
            Row(
              children: [
                Icon(
                  _ok! ? Icons.check_circle : Icons.error,
                  size: 18,
                  color: _ok! ? AppColors.green : AppColors.live,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _ok!
                        ? 'Connected'
                        : 'Cannot connect. Same Wi-Fi as the PC?',
                    style: TextStyle(
                      color: _ok! ? AppColors.green : AppColors.live,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () async {
            await ApiService.setServer(null);
            if (context.mounted) Navigator.of(context).pop(true);
          },
          child: const Text('Reset'),
        ),
        TextButton(
          onPressed: _testing ? null : _test,
          child: const Text('Test'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
