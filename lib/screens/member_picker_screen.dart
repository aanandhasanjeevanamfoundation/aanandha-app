import 'package:flutter/material.dart' hide Text;

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import 'package:flutter/services.dart';

import '../services/community_service.dart';
import '../services/contacts_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

/// Choose members from the registered members. Returns the chosen user ids
/// (and their names through [MemberPickResult]) or null when cancelled.
class MemberPickResult {
  const MemberPickResult(this.members);

  final List<MemberItem> members;
  List<int> get ids => [for (final m in members) m.userId];
}

class MemberPickerScreen extends StatefulWidget {
  const MemberPickerScreen({
    super.key,
    this.exclude = const {},
    this.selected = const [],
    this.title = 'Add members',
  });

  /// Members who are already in the community.
  final Set<int> exclude;

  /// Members that are already ticked.
  final List<MemberItem> selected;
  final String title;

  @override
  State<MemberPickerScreen> createState() => _MemberPickerScreenState();
}

class _MemberPickerScreenState extends State<MemberPickerScreen> {
  List<MemberItem> _all = [];
  late final Map<int, MemberItem> _picked = {
    for (final m in widget.selected) m.userId: m,
  };
  final _search = TextEditingController();
  var _loading = true;
  var _failed = false;
  Map<int, String> _phones = {};

  // Members who are saved in this phone's contacts, found on the first tap.
  Set<int>? _contactIds;
  var _contactsOnly = false;

  Future<void> _toggleContacts(bool on) async {
    if (!on) {
      setState(() => _contactsOnly = false);
      return;
    }
    try {
      _contactIds ??= await CommunityService.matchContacts(
        await ContactsService.numbers(),
      );
      if (!mounted) return;
      setState(() => _contactsOnly = true);
    } on PlatformException catch (e) {
      if (!mounted) return;
      showSnack(
        context,
        e.code == 'denied'
            ? 'Allow the contacts permission to use this'
            : 'Could not read your contacts',
      );
    } catch (_) {
      if (mounted) showSnack(context, 'Could not find your contacts');
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final list = await CommunityService.allMembers();
      try {
        _phones = await CommunityService.memberPhones();
      } catch (_) {
        // Search by number just stays off when this fails.
      }
      if (!mounted) return;
      setState(() {
        _all = [
          for (final m in list)
            if (!widget.exclude.contains(m.userId)) m,
        ];
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    final digits = q.replaceAll(RegExp(r'\D'), '');
    final shown = [
      for (final m in _all)
        if ((q.isEmpty ||
                m.name.toLowerCase().contains(q) ||
                (digits.isNotEmpty &&
                    (_phones[m.userId] ?? '').contains(digits))) &&
            (!_contactsOnly || _contactIds!.contains(m.userId)))
          m,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _failed
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Cannot connect to the server.\nCheck your internet and '
                      'try again.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _load,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: tr('Search by name or phone number'),
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilterChip(
                      avatar: const Icon(Icons.contacts_outlined, size: 18),
                      label: const Text('My contacts'),
                      selected: _contactsOnly,
                      onSelected: _toggleContacts,
                    ),
                  ),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              _contactsOnly
                                  ? 'None of your phone contacts are '
                                        'registered in this app yet.'
                                  : 'No members to add.\nMembers appear here '
                                        'after they register and login.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 12),
                          itemCount: shown.length,
                          itemBuilder: (_, i) {
                            final m = shown[i];
                            final on = _picked.containsKey(m.userId);
                            return CheckboxListTile(
                              value: on,
                              activeColor: AppColors.green,
                              secondary: MemberAvatar(name: m.name),
                              title: Text(
                                m.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onChanged: (v) => setState(() {
                                if (v == true) {
                                  _picked[m.userId] = m;
                                } else {
                                  _picked.remove(m.userId);
                                }
                              }),
                            );
                          },
                        ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                    child: FilledButton(
                      onPressed: () =>
                          Navigator.of(context)
                              .pop(MemberPickResult(_picked.values.toList())),
                      child: Text('Done  (${_picked.length} chosen)'),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
