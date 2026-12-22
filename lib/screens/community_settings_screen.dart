import 'dart:io';

import 'package:flutter/material.dart' hide Text;
import 'package:image_picker/image_picker.dart';

import '../services/community_theme.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/plain_app_bar.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/ui.dart';
import 'edit_profile_screen.dart';

/// Community settings: how the chats look. Choose the page colour or a photo
/// of your own, the colour of your bubbles and the text size.
class CommunitySettingsScreen extends StatefulWidget {
  const CommunitySettingsScreen({super.key});

  @override
  State<CommunitySettingsScreen> createState() =>
      _CommunitySettingsScreenState();
}

class _CommunitySettingsScreenState extends State<CommunitySettingsScreen> {
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    communityTheme.load();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (file == null) return;
      await communityTheme.setPhoto(File(file.path));
    } catch (_) {
      if (mounted) showSnack(context, 'Could not use the photo');
    }
  }

  /// Profile photo of the member (the same one as in Edit profile).
  Future<void> _pickProfilePhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (file == null) return;
      await appProfile.setPhoto(file.path);
    } catch (_) {
      if (mounted) showSnack(context, 'Could not use the photo');
    }
  }

  void _profilePhotoSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cream,
      builder: (sheet) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: AppColors.accent),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.of(sheet).pop();
                _pickProfilePhoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_camera_outlined, color: AppColors.accent),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.of(sheet).pop();
                _pickProfilePhoto(ImageSource.camera);
              },
            ),
            if (appProfile.photoPath.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Remove photo', style: TextStyle(color: Colors.red)),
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

  /// WhatsApp-style header: big round photo with a camera badge, the name,
  /// and a way into the full profile.
  Widget _profileCard() {
    return ListenableBuilder(
      listenable: appProfile,
      builder: (context, _) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            InkWell(
              onTap: _profilePhotoSheet,
              customBorder: const CircleBorder(),
              child: Stack(
                children: [
                  ProfileAvatar(radius: 38),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: AppColors.greenDark,
                      child: const Icon(
                        Icons.photo_camera_rounded,
                        size: 15,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appProfile.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.accentDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Your photo and name show in the community',
                    style: TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Edit profile',
              icon: Icon(Icons.edit_rounded, color: AppColors.accent),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const EditProfileScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _photoSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: Icon(Icons.photo_library, color: AppColors.accent),
              title: const Text('Photo from gallery'),
              onTap: () {
                Navigator.of(sheet).pop();
                _pickPhoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_camera, color: AppColors.accent),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.of(sheet).pop();
                _pickPhoto(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: plainAppBar('Community settings'),
      body: ListenableBuilder(
        listenable: communityTheme,
        builder: (context, _) {
          final t = communityTheme;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _profileCard(),
              if (t.hasShared) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.mint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'The admin chose the look of this community, so everyone '
                    'sees the same colours here. Your own choices below are '
                    'used in your other chats. If you are the admin, apply '
                    'them to everyone from Community info.',
                    style: TextStyle(fontSize: 13, color: AppColors.accentDark),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              _title('Chat look'),
              const SizedBox(height: 8),
              _preview(t),
              const SizedBox(height: 18),
              _title('Chat background'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 0; i < CommunityTheme.wallpapers.length; i++)
                    _swatch(
                      CommunityTheme.wallpapers[i].$2,
                      CommunityTheme.wallpapers[i].$1,
                      selected: t.photoPath == null && t.wallpaper == i,
                      onTap: () => t.setWallpaper(i),
                    ),
                  _photoSwatch(t),
                ],
              ),
              const SizedBox(height: 22),
              _title('My message colour'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 0; i < CommunityTheme.bubbles.length; i++)
                    _swatch(
                      CommunityTheme.bubbles[i].$2,
                      CommunityTheme.bubbles[i].$1,
                      selected: t.bubble == i,
                      onTap: () => t.setBubble(i),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              _title('Other members\' message colour'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 0; i < CommunityTheme.received.length; i++)
                    _swatch(
                      CommunityTheme.received[i].$2 ?? AppColors.card,
                      CommunityTheme.received[i].$1,
                      selected: t.receivedBubble == i,
                      onTap: () => t.setReceived(i),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              _title('Bubble shape'),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (var i = 0; i < CommunityTheme.shapes.length; i++)
                    ButtonSegment(
                      value: i,
                      label: Text(CommunityTheme.shapes[i].$1),
                    ),
                ],
                selected: {t.shape},
                onSelectionChanged: (s) => t.setShape(s.first),
              ),
              if (t.photoFile != null) ...[
                const SizedBox(height: 22),
                _title('Darken my photo'),
                Slider(
                  value: t.dim,
                  min: 0,
                  max: 0.6,
                  divisions: 6,
                  label: '${(t.dim / 0.6 * 100).round()}%',
                  onChanged: t.setDim,
                ),
              ],
              const SizedBox(height: 22),
              _title('Text size'),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (var i = 0; i < CommunityTheme.textScales.length; i++)
                    ButtonSegment(
                      value: i,
                      label: Text(CommunityTheme.textScales[i].$1),
                    ),
                ],
                selected: {t.textScale},
                onSelectionChanged: (s) => t.setTextScale(s.first),
              ),
              const SizedBox(height: 26),
              OutlinedButton.icon(
                onPressed: t.reset,
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('Reset to default'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _title(String s) => Text(
    s,
    style: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w800,
      color: AppColors.accentDark,
    ),
  );

  /// A small chat, drawn with the chosen look.
  Widget _preview(CommunityTheme t) {
    final photo = t.photoFile;
    final textColor = t.darkPage ? Colors.white : Colors.black87;
    Widget bubble(String text, {required bool mine}) => Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: mine ? t.bubbleColor : t.receivedColor(AppColors.card),
          borderRadius: BorderRadius.circular(t.radius),
        ),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(t.scale),
          ),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 15,
              color: mine ? Colors.black87 : (t.receivedText ?? Colors.black87),
            ),
          ),
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: 170,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: t.wallpaperColor,
          image: photo == null
              ? null
              : DecorationImage(
                  image: FileImage(photo),
                  fit: BoxFit.cover,
                  colorFilter: t.dimFilter,
                ),
        ),
        child: DefaultTextStyle(
          style: TextStyle(color: textColor),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              bubble('Namaste! Ready for today\'s class?', mine: false),
              bubble('Yes, see you there', mine: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _swatch(
    Color color,
    String name, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppColors.greenDark : Colors.black12,
                width: selected ? 3 : 1,
              ),
            ),
            child: selected
                ? Icon(
                    Icons.check_rounded,
                    color: color.computeLuminance() < 0.3
                        ? Colors.white
                        : AppColors.greenDark,
                  )
                : null,
          ),
        ),
        const SizedBox(height: 4),
        Text(name, style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
      ],
    );
  }

  /// "My photo": the member's own picture as the page behind the chat.
  Widget _photoSwatch(CommunityTheme t) {
    final photo = t.photoFile;
    final selected = photo != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: _photoSheet,
          customBorder: const CircleBorder(),
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.mint,
              shape: BoxShape.circle,
              image: photo == null
                  ? null
                  : DecorationImage(image: FileImage(photo), fit: BoxFit.cover),
              border: Border.all(
                color: selected ? AppColors.greenDark : Colors.black12,
                width: selected ? 3 : 1,
              ),
            ),
            child: photo == null
                ? Icon(Icons.add_a_photo_rounded, color: AppColors.accentDark)
                : null,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'My photo',
          style: TextStyle(fontSize: 11.5, color: AppColors.muted),
        ),
      ],
    );
  }
}
