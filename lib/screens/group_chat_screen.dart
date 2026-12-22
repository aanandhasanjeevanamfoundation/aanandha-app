import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../services/language_service.dart';
import '../widgets/app_text.dart';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../data/mock_data.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/community_service.dart';
import '../services/gallery_service.dart';
import '../theme/app_theme.dart';
import '../widgets/group_avatar.dart';
import '../widgets/ui.dart';
import '../services/community_theme.dart';
import 'community_screen.dart';
import 'community_settings_screen.dart';

/// The message a reply points at.
class ReplyQuote {
  const ReplyQuote({
    required this.id,
    required this.sender,
    required this.text,
    required this.hasImage,
    required this.deleted,
  });

  final int id;
  final String sender, text;
  final bool hasImage, deleted;

  String get preview => deleted
      ? 'This message was deleted'
      : (text.isNotEmpty ? text : (hasImage ? 'Photo' : ''));
}

/// One message in a chat.
class GroupMessage {
  const GroupMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.time,
    required this.mine,
    this.imageUrl,
    this.senderPhoto,
    this.deleted = false,
    this.read = false,
    this.replyTo,
  });

  factory GroupMessage.fromJson(Map<String, dynamic> j) {
    final r = j['replyTo'] as Map<String, dynamic>?;
    return GroupMessage(
      id: (j['id'] as num).toInt(),
      sender: j['sender'] as String? ?? '',
      text: j['text'] as String? ?? '',
      time:
          DateTime.tryParse(j['createdAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      mine: j['mine'] == true,
      imageUrl: j['imageUrl'] as String?,
      senderPhoto: j['senderPhoto'] as String?,
      deleted: j['deleted'] == true,
      read: j['read'] == true,
      replyTo: r == null
          ? null
          : ReplyQuote(
              id: (r['id'] as num).toInt(),
              sender: r['sender'] as String? ?? '',
              text: r['text'] as String? ?? '',
              hasImage: r['imageUrl'] != null,
              deleted: r['deleted'] == true,
            ),
    );
  }

  final int id;
  final String sender, text;
  final DateTime time;

  /// True when the signed-in member sent it (shown on the right).
  final bool mine;
  final String? imageUrl;

  /// Server path of the sender's profile picture, or null.
  final String? senderPhoto;
  final bool deleted;

  /// A one to one message the other member has opened (blue ticks).
  final bool read;
  final ReplyQuote? replyTo;
}

/// A chat screen like WhatsApp: a group chat (only its members see the
/// messages) or a one to one chat. New messages arrive by themselves. You can
/// send emojis and photos, reply to a message and delete your own.
class GroupChatScreen extends StatefulWidget {
  const GroupChatScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.path,
    this.direct = false,
    this.onInfo,
    this.readOnly = false,
    this.imageUrl,
    this.communityId,
    this.theme,
  });

  /// Server path of the group picture (communities), or null.
  final String? imageUrl;

  /// The community this chat belongs to (null for other chats). Its admin's
  /// look and the members' pictures apply here.
  final int? communityId;

  /// The look the admin chose for everyone when the chat was opened.
  final Map<String, int>? theme;

  /// The chat of a community group.
  GroupChatScreen.forGroup(CommunityGroup g, {Key? key})
    : this(
        key: key,
        title: g.name,
        subtitle: 'Group chat',
        icon: g.icon,
        path: '/groups/${g.id}/messages',
      );

  /// A one to one chat with the member [userId].
  // ignore: prefer_const_constructors_in_immutables
  GroupChatScreen.direct(int userId, String name, {Key? key})
    : this(
        key: key,
        title: name,
        subtitle: 'Chat',
        icon: Icons.person,
        path: '/chats/$userId/messages',
        direct: true,
      );

  final String title, subtitle, path;
  final IconData icon;

  /// One to one chats show read ticks.
  final bool direct;

  /// When set, an info button in the top bar opens the members.
  final VoidCallback? onInfo;

  /// Members who may only read (community chats are posted by admins).
  final bool readOnly;

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  static const _emojis = [
    '😀', '😁', '😂', '🤣', '😊', '😍', '😘', '😎',
    '🥰', '😇', '🙂', '😉', '😌', '🤗', '🤔', '😮',
    '😢', '😭', '😡', '🥳', '😴', '🙏', '👍', '👏',
    '🙌', '💪', '🤝', '👌', '✌️', '🤞', '❤️', '💚',
    '💛', '💙', '🔥', '✨', '🌟', '🌸', '🌿', '🌳',
    '🧘', '🕉️', '☮️', '🪷', '☀️', '🌙', '🌈', '🎉', //
  ];

  final _messages = <GroupMessage>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();
  final _picker = ImagePicker();
  Timer? _poll;
  var _loading = true;
  var _sending = false;
  var _needLogin = false;
  var _showEmoji = false;
  String? _error;
  GroupMessage? _replying;

  Timer? _lookTimer;

  /// The admin may change the look while the chat is open: ask again now and
  /// then, so every member sees the new colours without leaving the chat.
  Future<void> _refreshLook() async {
    final id = widget.communityId;
    if (id == null) return;
    try {
      final d = await CommunityService.details(id);
      if (mounted) communityTheme.setShared(d.theme);
    } catch (_) {
      // Keep the look we have; the next round tries again.
    }
  }

  @override
  void initState() {
    super.initState();
    communityTheme.load();
    if (widget.communityId != null) {
      communityTheme.setShared(widget.theme);
      _refreshLook();
      _lookTimer = Timer.periodic(
        const Duration(seconds: 20),
        (_) => _refreshLook(),
      );
    }
    _fetch();
    // Pick up new messages, deletes and read ticks every few seconds.
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => _fetch());
    _focus.addListener(() {
      if (_focus.hasFocus && _showEmoji) setState(() => _showEmoji = false);
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _lookTimer?.cancel();
    // Other chats use the member's own look again.
    if (widget.communityId != null) communityTheme.setShared(null);
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _nearBottom =>
      !_scroll.hasClients ||
      _scroll.position.pixels >= _scroll.position.maxScrollExtent - 140;

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  /// Loads the latest messages. The whole list is replaced so that deleted
  /// messages and read ticks update too.
  Future<void> _fetch() async {
    final token = appAuth.token;
    if (token == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Please login to join the chat.';
        });
      }
      return;
    }
    try {
      final list = await ApiService.getList(widget.path, token: token);
      if (!mounted) return;
      final fresh = [
        for (final j in list) GroupMessage.fromJson(j as Map<String, dynamic>),
      ];
      final grew =
          fresh.isNotEmpty &&
          (_messages.isEmpty || fresh.last.id != _messages.last.id);
      final stick = _nearBottom || _messages.isEmpty;
      setState(() {
        _messages
          ..clear()
          ..addAll(fresh);
        _loading = false;
        _error = null;
        _needLogin = false;
      });
      if (grew && stick) _toBottom();
      // Pictures of the last 3 days go to the gallery by themselves.
      final recent = DateTime.now().subtract(const Duration(days: 3));
      for (final m in fresh) {
        if (m.imageUrl != null && !m.deleted && m.time.isAfter(recent)) {
          GalleryService.saveFromServer(m.imageUrl!);
        }
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      final expired = e.code == 'unauthorized';
      if (expired) _poll?.cancel();
      setState(() {
        _loading = false;
        _needLogin = expired;
        if (_messages.isEmpty || expired) {
          _error = expired
              ? 'Your login has expired. Please login again.'
              : 'Cannot reach the server. Retrying...';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_messages.isEmpty) _error = 'Cannot reach the server. Retrying...';
      });
    }
  }

  /// Posts a message (text and/or a picture already on the server).
  Future<bool> _post({String text = '', String? imageUrl}) async {
    final token = appAuth.token;
    if (token == null) return false;
    try {
      final r = await ApiService.postJson(widget.path, {
        'text': text,
        'imageUrl': imageUrl,
        'replyTo': _replying?.id,
      }, token: token);
      final m = GroupMessage.fromJson(r);
      if (!_messages.any((x) => x.id == m.id)) {
        setState(() => _messages.add(m));
      }
      setState(() => _replying = null);
      _toBottom();
      return true;
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
      return false;
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending || appAuth.token == null) return;
    setState(() => _sending = true);
    if (await _post(text: text)) _input.clear();
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _sendPhoto(ImageSource source) async {
    final token = appAuth.token;
    if (token == null || _sending) return;
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (file == null) return;
      setState(() => _sending = true);
      final bytes = await file.readAsBytes();
      final name = file.name.toLowerCase();
      final ext = name.endsWith('.png')
          ? 'png'
          : name.endsWith('.webp')
          ? 'webp'
          : 'jpg';
      final url = await ApiService.uploadImage(bytes, ext, token: token);
      // A photo taken with the camera goes to the gallery too; one picked
      // from the gallery is already there.
      if (source == ImageSource.camera) {
        GalleryService.saveBytes(bytes, url);
      } else {
        GalleryService.markSaved(url);
      }
      await _post(imageUrl: url);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } catch (_) {
      if (mounted) showSnack(context, 'Could not send the photo');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _attach() {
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
                _sendPhoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_camera, color: AppColors.accent),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.of(sheet).pop();
                _sendPhoto(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _toggleEmoji() {
    if (_showEmoji) {
      setState(() => _showEmoji = false);
      _focus.requestFocus();
    } else {
      _focus.unfocus();
      setState(() => _showEmoji = true);
    }
  }

  void _addEmoji(String e) {
    final t = _input.text;
    final sel = _input.selection;
    final at = sel.isValid ? sel.start : t.length;
    _input.value = TextEditingValue(
      text: t.replaceRange(at, sel.isValid ? sel.end : t.length, e),
      selection: TextSelection.collapsed(offset: at + e.length),
    );
  }

  /// Long press: reply, copy, or delete your own message.
  void _menu(GroupMessage m) {
    if (m.deleted) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: Icon(Icons.reply, color: AppColors.accent),
              title: const Text('Reply'),
              onTap: () {
                Navigator.of(sheet).pop();
                setState(() => _replying = m);
                _focus.requestFocus();
              },
            ),
            if (m.text.isNotEmpty)
              ListTile(
                leading: Icon(Icons.copy, color: AppColors.accent),
                title: const Text('Copy'),
                onTap: () {
                  Navigator.of(sheet).pop();
                  Clipboard.setData(ClipboardData(text: m.text));
                  showSnack(context, 'Copied');
                },
              ),
            if (m.mine)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Delete'),
                onTap: () {
                  Navigator.of(sheet).pop();
                  _delete(m);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(GroupMessage m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Delete message?'),
        content: const Text('It will be removed for everyone in this chat.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(d).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(d).pop(true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiService.deleteJson(
        '${widget.path}/${m.id}',
        token: appAuth.token,
      );
      if (_replying?.id == m.id) setState(() => _replying = null);
      _fetch();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    }
  }

  String _clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  String _day(DateTime t) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(t.year, t.month, t.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
    ];
    return '${t.day} ${months[t.month - 1]} ${t.year}';
  }

  @override
  Widget build(BuildContext context) {
    // The look of the chat (page, bubbles, text size) is the member's choice.
    return ListenableBuilder(
      listenable: communityTheme,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final photo = communityTheme.photoFile;
    return PopScope(
      canPop: !_showEmoji,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _showEmoji) setState(() => _showEmoji = false);
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          // No green bar: white bar with dark text.
          backgroundColor: AppColors.card,
          foregroundColor: AppColors.accentDark,
          shape: const RoundedRectangleBorder(),
          systemOverlayStyle: AppColors.overlay,
          titleTextStyle: TextStyle(
            fontFamily: AppFonts.heading,
            fontSize: 20,
            color: AppColors.accentDark,
          ),
          actions: [
            IconButton(
              tooltip: tr('Chat settings'),
              icon: const Icon(Icons.palette_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CommunitySettingsScreen(),
                ),
              ),
            ),
            if (widget.onInfo != null)
              IconButton(
                tooltip: tr('Members'),
                icon: const Icon(Icons.info_outline),
                onPressed: widget.onInfo,
              ),
          ],
          title: Row(
            children: [
              widget.icon == Icons.person
                  ? MemberAvatar(name: widget.title, radius: 19)
                  : widget.imageUrl != null
                  ? GroupAvatar(imageUrl: widget.imageUrl, size: 38)
                  : IconBadge(icon: widget.icon, size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppFonts.heading,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      widget.subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // A soft green page behind the bubbles, like a chat wallpaper.
        backgroundColor: communityTheme.wallpaperColor,
        body: Container(
          decoration: photo == null
              ? null
              : BoxDecoration(
                  image: DecorationImage(
                    image: FileImage(photo),
                    fit: BoxFit.cover,
                    colorFilter: communityTheme.dimFilter,
                  ),
                ),
          child: Column(
          children: [
            Expanded(
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(communityTheme.scale),
                ),
                child: _list(),
              ),
            ),
            if (widget.readOnly)
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.all(14),
                  child: Text(
                    "Only admins can post here. You can read the messages.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
              )
            else
              _composer(),
            if (_showEmoji) _emojiPanel(),
          ],
        ),
        ),
      ),
    );
  }

  Widget _list() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppColors.muted),
              ),
              if (_needLogin || appAuth.token == null) ...[
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () => askLoginForChat(context),
                  child: const Text('Login'),
                ),
              ],
            ],
          ),
        ),
      );
    }
    if (_messages.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No messages yet.\nSay hello!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: AppColors.muted),
          ),
        ),
      );
    }
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
      itemCount: _messages.length,
      itemBuilder: (_, i) {
        final m = _messages[i];
        final newDay = i == 0 || _day(_messages[i - 1].time) != _day(m.time);
        return Column(
          children: [
            if (newDay) _dayChip(_day(m.time)),
            _bubble(m, showName: i == 0 || _messages[i - 1].sender != m.sender),
          ],
        );
      },
    );
  }

  Widget _dayChip(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.card.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: AppColors.muted,
        ),
      ),
    ),
  );

  /// Grey tick when sent, blue double tick when the other member read it.
  Widget _ticks(GroupMessage m) {
    if (!m.mine || m.deleted) return const SizedBox.shrink();
    if (!widget.direct) {
      return Icon(Icons.done, size: 16, color: AppColors.muted);
    }
    return Icon(
      Icons.done_all,
      size: 17,
      color: m.read ? const Color(0xFF1E88E5) : AppColors.muted,
    );
  }

  Widget _quote(ReplyQuote q, {required bool mine}) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(8),
      border: Border(left: BorderSide(color: AppColors.accent, width: 4)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          q.sender,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: AppColors.accent,
          ),
        ),
        Text(
          q.preview,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontStyle: q.deleted ? FontStyle.italic : FontStyle.normal,
            color: AppColors.muted,
          ),
        ),
      ],
    ),
  );

  Widget _bubble(GroupMessage m, {required bool showName}) {
    final mine = m.mine;
    // In a community, the sender's picture shows beside their messages.
    final avatar = !mine && widget.communityId != null && showName;
    final width = MediaQuery.of(context).size.width * (avatar ? 0.70 : 0.78);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: _withAvatar(m, avatar, GestureDetector(
        onLongPress: () => _menu(m),
        // Swipe right on a message to reply, like WhatsApp.
        onHorizontalDragEnd: (d) {
          if (!m.deleted && (d.primaryVelocity ?? 0) > 250) {
            setState(() => _replying = m);
            _focus.requestFocus();
          }
        },
        child: Container(
          constraints: BoxConstraints(maxWidth: width),
          margin: const EdgeInsets.symmetric(vertical: 2),
          padding: const EdgeInsets.fromLTRB(10, 7, 10, 5),
          decoration: BoxDecoration(
            color: mine
                ? AppColors.fill(communityTheme.bubbleColor)
                : communityTheme.receivedColor(AppColors.card),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(communityTheme.radius),
              topRight: Radius.circular(communityTheme.radius),
              bottomLeft: Radius.circular(mine ? communityTheme.radius : 3),
              bottomRight: Radius.circular(mine ? 3 : communityTheme.radius),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!mine && showName && m.sender.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    m.sender,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.accent,
                    ),
                  ),
                ),
              if (m.replyTo != null) _quote(m.replyTo!, mine: mine),
              if (m.deleted)
                Text(
                  'This message was deleted',
                  style: TextStyle(
                    fontSize: 15,
                    fontStyle: FontStyle.italic,
                    color: AppColors.muted,
                  ),
                )
              else ...[
                if (m.imageUrl != null)
                  GestureDetector(
                    onTap: () => _openPhoto(m.imageUrl!),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        ApiService.fileUrl(m.imageUrl!),
                        width: width - 20,
                        height: 200,
                        fit: BoxFit.cover,
                        loadingBuilder: (_, child, p) => p == null
                            ? child
                            : const SizedBox(
                                height: 200,
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                        errorBuilder: (_, _, _) => const SizedBox(
                          height: 80,
                          child: Center(child: Text('Photo not available')),
                        ),
                      ),
                    ),
                  ),
                if (m.text.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: m.imageUrl != null ? 6 : 0),
                    child: Text(
                      m.text,
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.3,
                        // Light text on the dark "other members" bubble.
                        color: mine ? null : communityTheme.receivedText,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 2),
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _clock(m.time),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: !mine && communityTheme.receivedText == Colors.white
                            ? Colors.white70
                            : AppColors.muted,
                      ),
                    ),
                    const SizedBox(width: 4),
                    _ticks(m),
                  ],
                ),
              ),
            ],
          ),
        ),
      )),
    );
  }

  /// The sender's picture (or first letter) at the left of their message. The
  /// next messages of the same sender keep the space but show no picture.
  Widget _withAvatar(GroupMessage m, bool show, Widget bubble) {
    if (widget.communityId == null || m.mine) return bubble;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox(
          width: 34,
          child: show
              ? MemberAvatar(name: m.sender, radius: 14, photoUrl: m.senderPhoto)
              : null,
        ),
        Flexible(child: bubble),
      ],
    );
  }

  void _openPhoto(String path) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            actions: [
              Builder(
                builder: (ctx) => IconButton(
                  tooltip: 'Save to gallery',
                  icon: const Icon(Icons.download_rounded),
                  onPressed: () async {
                    final error = await GalleryService.saveNow(path);
                    if (ctx.mounted) {
                      showSnack(ctx, error ?? 'Saved to your gallery');
                    }
                  },
                ),
              ),
            ],
          ),
          body: Center(
            child: InteractiveViewer(
              child: Image.network(ApiService.fileUrl(path)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _replyBar() {
    final r = _replying!;
    final who = r.mine ? 'You' : (r.sender.isEmpty ? widget.title : r.sender);
    final text = r.text.isNotEmpty ? r.text : 'Photo';
    return Container(
      color: AppColors.card,
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
        decoration: BoxDecoration(
          color: AppColors.fill(const Color(0xFFF1F5EE)),
          borderRadius: BorderRadius.circular(10),
          border: Border(
            left: BorderSide(color: AppColors.accent, width: 4),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    who,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.accent,
                    ),
                  ),
                  Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.muted),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => setState(() => _replying = null),
            ),
          ],
        ),
      ),
    );
  }

  Widget _composer() {
    final canType = appAuth.token != null;
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_replying != null) _replyBar(),
          Container(
            color: AppColors.card,
            padding: const EdgeInsets.fromLTRB(4, 6, 8, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: canType ? _toggleEmoji : null,
                  icon: Icon(
                    _showEmoji ? Icons.keyboard : Icons.emoji_emotions_outlined,
                    color: AppColors.accent,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _input,
                    focusNode: _focus,
                    enabled: canType,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 500,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: tr(canType ? 'Type a message' : 'Login to chat'),
                      counterText: '',
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: canType && !_sending ? _attach : null,
                  icon: Icon(Icons.attach_file, color: AppColors.accent),
                ),
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.green,
                  child: _sending
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : IconButton(
                          onPressed: canType ? _send : null,
                          icon: const Icon(Icons.send, color: Colors.white),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emojiPanel() => Container(
    height: 240,
    color: AppColors.card,
    child: GridView.count(
      crossAxisCount: 8,
      padding: const EdgeInsets.all(8),
      children: [
        for (final e in _emojis)
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => _addEmoji(e),
            child: Center(child: Text(e, style: const TextStyle(fontSize: 26))),
          ),
      ],
    ),
  );
}
