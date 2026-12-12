import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/language_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/plain_app_bar.dart';

/// The saved answers of the form.
class BodyDetails {
  const BodyDetails(this.age, this.height, this.weight, this.sex);

  final int age;
  final double height, weight;
  final String sex;

  /// Null until the form has been filled.
  static Future<BodyDetails?> load() async {
    final p = await SharedPreferences.getInstance();
    final age = num.tryParse(p.getString('bodyAge') ?? '');
    final height = double.tryParse(p.getString('bodyHeight') ?? '');
    final weight = double.tryParse(p.getString('bodyWeight') ?? '');
    final sex = p.getString('bodySex');
    if (age == null || height == null || weight == null || sex == null) {
      return null;
    }
    return BodyDetails(age.toInt(), height, weight, sex);
  }
}

/// The weight saved on one day, for the progress report.
class BodyEntry {
  const BodyEntry(this.day, this.weight);

  final DateTime day;
  final double weight;

  static const _key = 'bodyHistory';

  static Future<List<BodyEntry>> load() async {
    final p = await SharedPreferences.getInstance();
    final map = jsonDecode(p.getString(_key) ?? '{}') as Map<String, dynamic>;
    return [
      for (final e in map.entries)
        BodyEntry(DateTime.parse(e.key), (e.value as num).toDouble()),
    ];
  }

  /// Keeps one weight for each day: saving again replaces today's.
  static Future<void> record(double weight) async {
    final p = await SharedPreferences.getInstance();
    final map = jsonDecode(p.getString(_key) ?? '{}') as Map<String, dynamic>;
    map[DateTime.now().toIso8601String().substring(0, 10)] = weight;
    await p.setString(_key, jsonEncode(map));
  }
}

/// The member's age, height, weight and sex, asked before the first journey.
/// Saved on the phone. Pops with true when saved.
class BodyDetailsScreen extends StatefulWidget {
  const BodyDetailsScreen({super.key});

  static const _age = 'bodyAge';
  static const _height = 'bodyHeight';
  static const _weight = 'bodyWeight';
  static const _sex = 'bodySex';

  /// True once the form has been filled on this phone.
  static Future<bool> filled() async {
    final p = await SharedPreferences.getInstance();
    return p.containsKey(_sex);
  }

  @override
  State<BodyDetailsScreen> createState() => _BodyDetailsScreenState();
}

class _BodyDetailsScreenState extends State<BodyDetailsScreen> {
  final _form = GlobalKey<FormState>();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  String? _sex;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _age.text = p.getString(BodyDetailsScreen._age) ?? '';
      _height.text = p.getString(BodyDetailsScreen._height) ?? '';
      _weight.text = p.getString(BodyDetailsScreen._weight) ?? '';
      _sex = p.getString(BodyDetailsScreen._sex);
    });
  }

  @override
  void dispose() {
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final p = await SharedPreferences.getInstance();
    await p.setString(BodyDetailsScreen._age, _age.text.trim());
    await p.setString(BodyDetailsScreen._height, _height.text.trim());
    await p.setString(BodyDetailsScreen._weight, _weight.text.trim());
    await p.setString(BodyDetailsScreen._sex, _sex!);
    await BodyEntry.record(double.parse(_weight.text.trim()));
    if (mounted) Navigator.of(context).pop(true);
  }

  Widget _number(
    TextEditingController controller,
    String label,
    num min,
    num max,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
      decoration: InputDecoration(labelText: tr(label)),
      validator: (v) {
        final n = num.tryParse((v ?? '').trim());
        return n == null || n < min || n > max
            ? '${tr('Enter a number between')} $min - $max'
            : null;
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: plainAppBar('Fill your details'),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _number(_age, 'Age', 5, 120),
            _number(_height, 'Height (cm)', 50, 250),
            _number(_weight, 'Weight (kg)', 10, 300),
            DropdownButtonFormField<String>(
              key: ValueKey(_sex),
              initialValue: _sex,
              decoration: InputDecoration(labelText: tr('Sex')),
              items: [
                for (final s in const ['Male', 'Female', 'Other'])
                  DropdownMenuItem(value: s, child: Text(s)),
              ],
              onChanged: (v) => _sex = v,
              validator: (v) => v == null ? tr('Required') : null,
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.greenDark,
                foregroundColor: Colors.white,
              ),
              onPressed: _save,
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
