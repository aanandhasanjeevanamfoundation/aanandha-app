import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import 'package:image_picker/image_picker.dart';

import '../data/place_data.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/ui.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const _genders = ['Male', 'Female', 'Other'];

  final _formKey = GlobalKey<FormState>();
  late final _first = TextEditingController(text: appProfile.firstName);
  late final _last = TextEditingController(text: appProfile.lastName);
  late final _email = TextEditingController(text: appProfile.email);
  late final _state = TextEditingController(text: appProfile.state);
  late final _district = TextEditingController(text: appProfile.district);
  final _districtFocus = FocusNode();
  late String _country = appProfile.country.isEmpty
      ? india
      : appProfile.country;
  List<Country> _countries = countryService.countries;
  late String _gender = _genders.contains(appProfile.gender)
      ? appProfile.gender
      : '';
  DateTime? _dob = appProfile.dob;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    countryService.load().then((list) {
      if (mounted) setState(() => _countries = list);
    });
  }

  @override
  void dispose() {
    _state.dispose();
    _first.dispose();
    _last.dispose();
    _email.dispose();
    _district.dispose();
    _districtFocus.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 30),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 800,
        imageQuality: 85,
      );
      if (file == null) return;
      await appProfile.setPhoto(file.path);
    } catch (_) {
      if (mounted) showSnack(context, 'Could not get the photo');
    }
  }

  void _photoOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cream,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.green,
              ),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.of(sheet).pop();
                _pickPhoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_camera_outlined,
                color: AppColors.green,
              ),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.of(sheet).pop();
                _pickPhoto(ImageSource.camera);
              },
            ),
            if (appProfile.photoPath.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text(
                  'Remove Photo',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.of(sheet).pop();
                  appProfile.removePhoto();
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      // The empty field may be scrolled out of sight, so say it here too.
      showSnack(context, 'Fill the required fields');
      return;
    }
    setState(() => _saving = true);
    await appProfile.update(
      firstName: _first.text.trim(),
      lastName: _last.text.trim(),
      email: _email.text.trim(),
      gender: _gender,
      country: _country,
      state: _state.text.trim(),
      district: _district.text.trim(),
      dob: _dob,
      clearDob: _dob == null,
    );
    if (!mounted) return;
    showSnack(context, 'Profile updated');
    Navigator.of(context).pop();
  }

  bool get _isIndia => _country == india;

  /// A district was chosen from the list: the state and country follow.
  void _pickDistrict(String district) {
    setState(() {
      _district.text = district;
      _state.text = tamilNadu;
      _country = india;
    });
    _districtFocus.unfocus();
  }

  /// The member typed a full district name: treat it as chosen.
  void _typedDistrict(String text) {
    final q = text.trim().toLowerCase();
    final match = tamilNaduDistricts.where((d) => d.toLowerCase() == q);
    if (match.isNotEmpty && (_state.text != tamilNadu || _country != india)) {
      setState(() {
        _state.text = tamilNadu;
        _country = india;
      });
    }
  }

  /// Country, then State and District. For India the State and (for Tamil
  /// Nadu) the District are lists; for other countries State / Region is typed.
  List<Widget> _placeFields() {
    // The saved country may be missing from the list (offline): keep it.
    final names = {for (final c in _countries) c.name};
    final countries = [
      ..._countries,
      if (!names.contains(_country)) Country('', _country, ''),
    ];
    // Until another state is chosen, India shows the Tamil Nadu districts, so
    // picking one fills in the state by itself.
    final inTamilNadu =
        _isIndia && (_state.text.isEmpty || _state.text == tamilNadu);
    return [
      const SizedBox(height: 14),
      DropdownButtonFormField<String>(
        initialValue: _country,
        isExpanded: true,
        menuMaxHeight: 360,
        decoration: InputDecoration(labelText: tr('Country')),
        items: [
          for (final c in countries)
            DropdownMenuItem(
              value: c.name,
              child: Text(
                c.flag.isEmpty ? c.name : '${c.flag}  ${c.name}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (v) => setState(() {
          _country = v ?? india;
          _state.clear();
          _district.clear();
        }),
      ),
      const SizedBox(height: 14),
      if (_isIndia)
        DropdownButtonFormField<String>(
          // A new key makes the list start fresh after the country changes.
          key: ValueKey('state-$_country-${_state.text}'),
          initialValue: indiaStates.contains(_state.text) ? _state.text : null,
          isExpanded: true,
          menuMaxHeight: 360,
          decoration: InputDecoration(labelText: tr('State')),
          items: [
            for (final s in indiaStates)
              DropdownMenuItem(value: s, child: Text(s)),
          ],
          onChanged: (v) => setState(() {
            _state.text = v ?? '';
            _district.clear();
          }),
        )
      else
        TextFormField(
          controller: _state,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: tr('State / Region')),
        ),
      const SizedBox(height: 14),
      if (inTamilNadu)
        // Type a name and the matching districts show up; picking one fills
        // in the state and country by itself.
        RawAutocomplete<String>(
          textEditingController: _district,
          focusNode: _districtFocus,
          optionsBuilder: (value) {
            final q = value.text.trim().toLowerCase();
            if (q.isEmpty) return tamilNaduDistricts;
            return tamilNaduDistricts.where((d) => d.toLowerCase().contains(q));
          },
          onSelected: _pickDistrict,
          fieldViewBuilder: (context, controller, focus, onSubmit) =>
              TextFormField(
                controller: controller,
                focusNode: focus,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: tr('District'),
                  suffixIcon: const Icon(Icons.search),
                ),
                onChanged: _typedDistrict,
                onFieldSubmitted: (_) => onSubmit(),
              ),
          optionsViewBuilder: (context, onSelected, options) => Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(14),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: 240,
                  maxWidth: MediaQuery.sizeOf(context).width - 40,
                ),
                child: ListView(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  children: [
                    for (final o in options)
                      ListTile(
                        dense: true,
                        title: Text(o),
                        onTap: () => onSelected(o),
                      ),
                  ],
                ),
              ),
            ),
          ),
        )
      else
        TextFormField(
          controller: _district,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: tr('District')),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // No green bar: the page colour, dark green title and back arrow.
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.greenDark,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        centerTitle: false,
        shape: const RoundedRectangleBorder(),
        title: const Text(
          'Edit Profile',
          style: TextStyle(
            fontFamily: AppFonts.heading,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppColors.greenDark,
          ),
        ),
      ),
      // Save stays on screen, above the phone's navigation buttons.
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Save Changes'),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: GestureDetector(
                  onTap: _photoOptions,
                  child: Stack(
                    children: [
                      const ProfileAvatar(radius: 52),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: const BoxDecoration(
                            color: AppColors.green,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _first,
                textCapitalization: TextCapitalization.words,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
                decoration: InputDecoration(labelText: tr('First Name *')),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _last,
                textCapitalization: TextCapitalization.words,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
                decoration: InputDecoration(labelText: tr('Last Name *')),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return null;
                  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)
                      ? null
                      : 'Enter a valid email';
                },
                decoration: InputDecoration(labelText: tr('Email')),
              ),
              const SizedBox(height: 14),
              TextFormField(
                initialValue: appProfile.phone.isEmpty
                    ? ''
                    : '+91 ${appProfile.phone}',
                enabled: false,
                decoration: InputDecoration(
                  labelText: tr('Phone Number'),
                  helperText: 'Verified with OTP. It cannot be edited here.',
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: _pickDob,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: tr('Date of Birth'),
                    suffixIcon: _dob == null
                        ? const Icon(Icons.calendar_today, size: 20)
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(() => _dob = null),
                          ),
                  ),
                  child: Text(
                    _dob == null ? 'Select date' : _formatDate(_dob!),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _gender.isEmpty ? null : _gender,
                decoration: InputDecoration(labelText: tr('Gender')),
                items: [
                  for (final g in _genders)
                    DropdownMenuItem(value: g, child: Text(g)),
                ],
                onChanged: (v) => setState(() => _gender = v ?? ''),
              ),
              const SizedBox(height: 14),
              ..._placeFields(),
            ],
          ),
        ),
      ),
    );
  }
}
