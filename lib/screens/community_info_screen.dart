import 'dart:io';

import 'package:flutter/material.dart' hide Text;
import 'package:image_picker/image_picker.dart';

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/community_service.dart';
import '../services/community_theme.dart';
import '../services/link_service.dart';
import '../theme/app_theme.dart';
import '../widgets/design.dart';
import '../widgets/group_avatar.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/ui.dart';
import 'member_picker_screen.dart';

/// The members of a community. The owner can add and remove members and
/// delete the community; everyone else can leave it.
class CommunityInfoScreen extends StatefulWidget {
  const CommunityInfoScreen({super.key, required this.id});

  final int id;

  @override
  State<CommunityInfoScreen> createState() => _CommunityInfoScreenState();
}

class _CommunityInfoScreenState extends State<CommunityInfoScreen> {
  CommunityDetails? _d;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await CommunityService.details(widget.id);
      if (mounted) {
        setState(() {
          _d = d;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  var _savingImage = false;

  /// Admin: pick a picture, send it to the server, and make it the group
  /// picture for every member.
  Future<void> _pickGroupImage(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 800,
        imageQuality: 80,
      );
      if (file == null) return;
      setState(() => _savingImage = true);
      final bytes = await File(file.path).readAsBytes();
      final lower = file.path.toLowerCase();
      final ext = lower.endsWith('.png') ? 'png' : 'jpg';
      final url = await ApiService.uploadImage(
        bytes,
        ext,
        token: appAuth.token,
      );
      await CommunityService.setImage(widget.id, url);
      await _load();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } catch (_) {
      if (mounted) showSnack(context, 'Could not set the group picture');
    } finally {
      if (mounted) setState(() => _savingImage = false);
    }
  }

  Future<void> _removeGroupImage() async {
    setState(() => _savingImage = true);
    try {
      await CommunityService.setImage(widget.id, null);
      await _load();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } catch (_) {
      if (mounted) showSnack(context, 'Could not remove the picture');
    } finally {
      if (mounted) setState(() => _savingImage = false);
    }
  }

  void _groupImageSheet(CommunityDetails d) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: AppColors.accent),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.of(sheet).pop();
                _pickGroupImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_camera_outlined, color: AppColors.accent),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.of(sheet).pop();
                _pickGroupImage(ImageSource.camera);
              },
            ),
            if ((d.imageUrl ?? '').isNotEmpty)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text(
                  'Remove picture',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.of(sheet).pop();
                  _removeGroupImage();
                },
              ),
          ],
        ),
      ),
    );
  }

  var _savingLook = false;

  /// Admin: the chat colours, page and bubble shape the admin picked in Chat
  /// settings become the look of this community for every member.
  Future<void> _setLook(bool everyone) async {
    setState(() => _savingLook = true);
    try {
      await communityTheme.load();
      await CommunityService.setTheme(
        widget.id,
        everyone ? communityTheme.ownLook : null,
      );
      await _load();
      if (mounted) {
        showSnack(
          context,
          everyone
              ? 'Everyone now sees this look'
              : 'Members can use their own look again',
        );
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } catch (_) {
      if (mounted) showSnack(context, 'Could not change the look');
    } finally {
      if (mounted) setState(() => _savingLook = false);
    }
  }

  Widget _lookCard(CommunityDetails d) {
    final on = d.theme != null;
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Community look',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.accentDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            on
                ? 'Every member sees the colours you chose.'
                : 'Each member uses their own chat colours. Pick colours in '
                      'Chat settings (the palette button in the chat), then '
                      'apply them to everyone here.',
            style: TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _savingLook ? null : () => _setLook(true),
              icon: const Icon(Icons.palette_outlined),
              label: Text(on ? 'Update look for everyone' : 'Use my look for everyone'),
            ),
          ),
          if (on)
            TextButton(
              onPressed: _savingLook ? null : () => _setLook(false),
              child: const Text('Let members choose their own'),
            ),
        ],
      ),
    );
  }

  Future<void> _run(Future<void> Function() job, String error) async {
    try {
      await job();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } catch (_) {
      if (mounted) showSnack(context, error);
    }
  }

  Future<void> _add() async {
    final d = _d!;
    final r = await Navigator.of(context).push<MemberPickResult>(
      MaterialPageRoute(
        builder: (_) =>
            MemberPickerScreen(exclude: {for (final m in d.members) m.userId}),
      ),
    );
    if (r == null || r.ids.isEmpty || !mounted) return;
    await _run(() => CommunityService.addMembers(d.id, r.ids), 'Could not add');
    if (!mounted) return;
    showSnack(context, '${r.ids.length} member(s) added');
    _load();
  }

  /// Adds members by their WhatsApp numbers, typed or pasted.
  Future<void> _addNumbers() async {
    var typed = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Add by WhatsApp number'),
        content: TextField(
          autofocus: true,
          keyboardType: TextInputType.multiline,
          minLines: 3,
          maxLines: 8,
          onChanged: (v) => typed = v,
          decoration: InputDecoration(
            hintText: tr('One number on each line'),
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok != true || typed.trim().isEmpty || !mounted) return;
    await _run(() async {
      final r = await CommunityService.addNumbers(widget.id, typed);
      if (mounted) showSnack(context, r.summary);
    }, 'Could not add');
    if (mounted) _load();
  }

  /// Opens WhatsApp with an invitation ready; the admin presses send.
  Future<void> _invite(String phone) async {
    final d = _d!;
    final message =
        'You are added to "${d.name}" on Aanandha Sanjeevanam. Install the '
        'app and register with this number: ${d.appUrl}';
    final url = Uri.https('wa.me', '/91$phone', {'text': message});
    var opened = false;
    try {
      opened = await LinkService.open(url.toString());
    } catch (_) {
      // WhatsApp is not there to open it.
    }
    if (!opened && mounted) showSnack(context, 'Could not open WhatsApp');
  }

  Future<void> _cancelInvite(String phone) async {
    await _run(
      () => CommunityService.removeInvite(widget.id, phone),
      'Could not remove',
    );
    if (mounted) _load();
  }

  Future<void> _remove(CommunityMember m) async {
    final ok = await _confirm(
      'Remove ${m.name}?',
      'They will no longer see this community.',
      'Remove',
    );
    if (ok != true || !mounted) return;
    await _run(
      () => CommunityService.removeMember(widget.id, m.userId),
      'Could not remove',
    );
    _load();
  }

  Future<void> _setChat(CommunityMember m, bool allowed) async {
    await _run(
      () => CommunityService.setChat(widget.id, m.userId, allowed),
      'Could not change the permission',
    );
    if (mounted) _load();
  }

  Future<void> _leave() async {
    final ok = await _confirm(
      'Leave this community?',
      'You will no longer see its messages.',
      'Leave',
    );
    if (ok != true || !mounted) return;
    final me = _d!.members.firstWhere((m) => m.isMe).userId;
    await _run(
      () => CommunityService.removeMember(widget.id, me),
      'Could not leave',
    );
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _deleteAll() async {
    final ok = await _confirm(
      'Delete this community?',
      'All its messages are deleted for everyone. This cannot be undone.',
      'Delete',
    );
    if (ok != true || !mounted) return;
    await _run(() => CommunityService.delete(widget.id), 'Could not delete');
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<bool?> _confirm(String title, String text, String action) {
    return showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return Scaffold(
      appBar: plainAppBar('Community info'),
      body: d == null
          ? Center(
              child: _failed
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Cannot connect to the server.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Try again'),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: InkWell(
                    // Only the admin can change the group picture.
                    onTap: d.isOwner && !_savingImage
                        ? () => _groupImageSheet(d)
                        : null,
                    customBorder: const CircleBorder(),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        GroupAvatar(imageUrl: d.imageUrl, size: 96),
                        if (_savingImage)
                          const SizedBox(
                            width: 96,
                            height: 96,
                            child: CircularProgressIndicator(),
                          ),
                        if (d.isOwner && !_savingImage)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: CircleAvatar(
                              radius: 15,
                              backgroundColor: AppColors.greenDark,
                              child: const Icon(
                                Icons.photo_camera_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (d.isOwner)
                  Center(
                    child: TextButton.icon(
                      onPressed: _savingImage ? null : () => _groupImageSheet(d),
                      icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                      label: Text(
                        (d.imageUrl ?? '').isEmpty
                            ? 'Add group photo'
                            : 'Change group photo',
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 12),
                Text(
                  d.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppFonts.heading,
                    fontSize: 24,
                    color: AppColors.text,
                  ),
                ),
                if (d.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    d.description,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted),
                  ),
                ],
                const SizedBox(height: 20),
                if (d.isOwner) _lookCard(d),
                SectionHeader('${d.members.length} members'),
                if (d.isOwner)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: OutlinedButton.icon(
                      onPressed: _add,
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const Text('Add members'),
                    ),
                  ),
                if (d.isOwner)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FilledButton.icon(
                      onPressed: _addNumbers,
                      icon: const Icon(Icons.dialpad),
                      label: const Text('Add by WhatsApp number'),
                    ),
                  ),
                for (final m in d.members)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: MemberAvatar(
                      name: m.name,
                      radius: 22,
                      photoUrl: m.photoUrl,
                    ),
                    title: Text(
                      m.isMe ? '${m.name} (You)' : m.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: m.isOwner
                        ? const Text('Owner')
                        : d.isOwner && m.canPost != null
                        ? Text(m.canPost! ? 'Chat allowed' : 'Read only')
                        : null,
                    trailing: d.isOwner && !m.isOwner
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Chat permission: on = can send messages.
                              if (m.canPost != null)
                                Switch(
                                  value: m.canPost!,
                                  onChanged: (v) => _setChat(m, v),
                                ),
                              IconButton(
                                tooltip: tr('Remove'),
                                icon: const Icon(
                                  Icons.person_remove_outlined,
                                  color: AppColors.live,
                                ),
                                onPressed: () => _remove(m),
                              ),
                            ],
                          )
                        : null,
                  ),
                if (d.invites.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const SectionHeader('Waiting to register'),
                  for (final phone in d.invites)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        phone,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: tr('Invite on WhatsApp'),
                            icon: Icon(
                              Icons.send,
                              color: AppColors.accent,
                            ),
                            onPressed: () => _invite(phone),
                          ),
                          IconButton(
                            tooltip: tr('Remove'),
                            icon: const Icon(
                              Icons.close,
                              color: AppColors.live,
                            ),
                            onPressed: () => _cancelInvite(phone),
                          ),
                        ],
                      ),
                    ),
                ],
                const SizedBox(height: 20),
                if (d.isOwner)
                  OutlinedButton.icon(
                    onPressed: _deleteAll,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.live,
                      side: const BorderSide(color: AppColors.live),
                    ),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete community'),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: _leave,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.live,
                      side: const BorderSide(color: AppColors.live),
                    ),
                    icon: const Icon(Icons.exit_to_app),
                    label: const Text('Leave community'),
                  ),
              ],
            ),
    );
  }
}
