import 'package:flutter/material.dart' hide Text;

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import '../services/api_service.dart';
import '../services/community_service.dart';
import '../theme/app_theme.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';
import 'community_chat.dart';
import 'member_picker_screen.dart';

/// Create a new community: a name, a short description and the members to
/// add. The creator becomes its owner and can add or remove members later.
class CreateCommunityScreen extends StatefulWidget {
  const CreateCommunityScreen({super.key});

  @override
  State<CreateCommunityScreen> createState() => _CreateCommunityScreenState();
}

class _CreateCommunityScreenState extends State<CreateCommunityScreen> {
  final _name = TextEditingController();
  final _about = TextEditingController();
  List<MemberItem> _members = [];
  var _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _about.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final r = await Navigator.of(context).push<MemberPickResult>(
      MaterialPageRoute(builder: (_) => MemberPickerScreen(selected: _members)),
    );
    if (r != null && mounted) setState(() => _members = r.members);
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showSnack(context, 'Give the community a name');
      return;
    }
    setState(() => _busy = true);
    try {
      final id = await CommunityService.create(name, _about.text.trim(), [
        for (final m in _members) m.userId,
      ]);
      if (!mounted) return;
      final info = CommunityInfo(
        id: id,
        name: name,
        description: _about.text.trim(),
        isOwner: true,
        members: _members.length + 1,
      );
      // Replace this page with the new community's chat.
      await Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => communityChat(info)));
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } catch (_) {
      if (mounted) showSnack(context, 'Could not create the community');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: plainAppBar('New community'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Center(child: IconBadge(icon: Icons.groups, size: 72)),
          const SizedBox(height: 18),
          TextField(
            controller: _name,
            maxLength: 60,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: tr('Community name'),
              prefixIcon: Icon(Icons.edit_outlined),
              counterText: '',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _about,
            maxLength: 200,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: tr('What is it about? (optional)'),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Members',
                  style: TextStyle(
                    fontFamily: AppFonts.heading,
                    fontSize: 18,
                    color: AppColors.text,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _pick,
                icon: const Icon(Icons.person_add_alt_1),
                label: Text(_members.isEmpty ? 'Add members' : 'Change'),
              ),
            ],
          ),
          if (_members.isEmpty)
            const Text(
              'You can add members now or later. You are the owner.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in _members)
                  Chip(
                    avatar: MemberAvatar(name: m.name, radius: 12),
                    label: Text(m.name),
                    onDeleted: () => setState(() => _members.remove(m)),
                  ),
              ],
            ),
          const SizedBox(height: 26),
          FilledButton.icon(
            onPressed: _busy ? null : _create,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            label: Text(_busy ? 'Creating...' : 'Create community'),
          ),
        ],
      ),
    );
  }
}
