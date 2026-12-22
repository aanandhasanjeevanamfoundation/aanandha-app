import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'ui.dart';

/// Round group picture. Shows the picture the admin set for the community
/// (served from the server), otherwise the group icon.
class GroupAvatar extends StatelessWidget {
  const GroupAvatar({super.key, this.imageUrl, this.size = 50});

  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    final fallback = IconBadge(icon: Icons.groups, size: size);
    if (url == null || url.isEmpty) return fallback;
    return ClipOval(
      child: Image.network(
        ApiService.fileUrl(url),
        width: size,
        height: size,
        fit: BoxFit.cover,
        // While it loads, and when it cannot be loaded, show the icon.
        loadingBuilder: (_, child, p) => p == null ? child : fallback,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}
