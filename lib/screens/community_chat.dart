import 'package:flutter/material.dart';

import '../services/community_service.dart';
import 'community_info_screen.dart';
import 'group_chat_screen.dart';

/// The chat of a community, with a button that opens its members.
Widget communityChat(CommunityInfo c) => Builder(
  builder: (context) => GroupChatScreen(
    title: c.name,
    subtitle: '${c.members} members',
    icon: Icons.groups_outlined,
    imageUrl: c.imageUrl,
    communityId: c.id,
    theme: c.theme,
    readOnly: !c.isOwner && !c.canPost,
    path: '/communities/${c.id}/messages',
    onInfo: () => Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => CommunityInfoScreen(id: c.id))),
  ),
);
