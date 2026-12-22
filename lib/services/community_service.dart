import 'api_service.dart';
import 'auth_service.dart';

/// A community the member belongs to, for the list.
class CommunityInfo {
  const CommunityInfo({
    required this.id,
    required this.name,
    required this.description,
    required this.isOwner,
    required this.members,
    this.canPost = false,
    this.imageUrl,
    this.theme,
    this.lastSender,
    this.lastText,
    this.lastAt,
  });

  factory CommunityInfo.fromJson(Map<String, dynamic> j) => CommunityInfo(
    id: (j['id'] as num).toInt(),
    name: j['name'] as String? ?? '',
    description: j['description'] as String? ?? '',
    isOwner: j['isOwner'] == true,
    members: (j['members'] as num?)?.toInt() ?? 1,
    canPost: j['canPost'] == true,
    imageUrl: j['imageUrl'] as String?,
    theme: _themeOf(j['theme']),
    lastSender: j['lastSender'] as String?,
    lastText: j['lastText'] as String?,
    lastAt: DateTime.tryParse(j['lastAt'] as String? ?? '')?.toLocal(),
  );

  final int id, members;
  final String name, description;
  final bool isOwner;

  /// Server path of the group picture, or null.
  final String? imageUrl;

  /// The look the admin chose for everyone (wallpaper, bubble, received,
  /// shape as numbers), or null when each member uses their own.
  final Map<String, int>? theme;

  /// The admin allowed this member to chat.
  final bool canPost;
  final String? lastSender, lastText;
  final DateTime? lastAt;
}

/// The admin's look as numbers, or null when there is none (or it is bad).
Map<String, int>? _themeOf(Object? j) {
  if (j is! Map) return null;
  final out = <String, int>{};
  for (final k in const ['wallpaper', 'bubble', 'received', 'shape']) {
    final v = j[k];
    if (v is! num) return null;
    out[k] = v.toInt();
  }
  return out;
}

class CommunityMember {
  const CommunityMember({
    required this.userId,
    required this.name,
    required this.isOwner,
    required this.isMe,
    this.canPost,
    this.photoUrl,
  });

  factory CommunityMember.fromJson(Map<String, dynamic> j) => CommunityMember(
    userId: (j['userId'] as num).toInt(),
    name: j['name'] as String? ?? 'Member',
    isOwner: j['isOwner'] == true,
    isMe: j['isMe'] == true,
    canPost: j['canPost'] as bool?,
    photoUrl: j['photoUrl'] as String?,
  );

  final int userId;
  final String name;
  final bool isOwner, isMe;

  /// Server path of the member's profile picture, or null.
  final String? photoUrl;

  /// Chat permission; null when the server does not have this feature yet.
  final bool? canPost;
}

class CommunityDetails {
  const CommunityDetails({
    required this.id,
    required this.name,
    required this.description,
    required this.isOwner,
    required this.members,
    this.invites = const [],
    this.appUrl = '',
    this.imageUrl,
    this.theme,
  });

  factory CommunityDetails.fromJson(Map<String, dynamic> j) => CommunityDetails(
    id: (j['id'] as num).toInt(),
    name: j['name'] as String? ?? '',
    description: j['description'] as String? ?? '',
    imageUrl: j['imageUrl'] as String?,
    theme: _themeOf(j['theme']),
    isOwner: j['isOwner'] == true,
    members: [
      for (final m in j['members'] as List<dynamic>)
        CommunityMember.fromJson(m as Map<String, dynamic>),
    ],
    invites: [for (final p in j['invites'] as List<dynamic>? ?? []) '$p'],
    appUrl: j['appUrl'] as String? ?? '',
  );

  final int id;
  final String name, description;
  final bool isOwner;

  /// Server path of the group picture, or null.
  final String? imageUrl;

  /// The look the admin chose for everyone, or null.
  final Map<String, int>? theme;
  final List<CommunityMember> members;

  /// Admin only: numbers added that have not registered in the app yet.
  final List<String> invites;

  /// The app download link for inviting those numbers.
  final String appUrl;
}

/// What happened to the numbers that were typed.
class AddNumbersResult {
  const AddNumbersResult(this.added, this.already, this.waiting);

  /// Joined now, already members, and waiting to register.
  final int added, already, waiting;

  String get summary => [
    '$added added',
    if (already > 0) '$already already in',
    if (waiting > 0) '$waiting waiting to register',
  ].join(', ');
}

/// Someone who can be added to a community.
class MemberItem {
  const MemberItem(this.userId, this.name);

  final int userId;
  final String name;
}

/// Talks to the /communities part of the backend.
class CommunityService {
  static String? get _token => appAuth.token;

  static Future<List<CommunityInfo>> mine() async {
    final list = await ApiService.getList('/communities', token: _token);
    return [
      for (final j in list) CommunityInfo.fromJson(j as Map<String, dynamic>),
    ];
  }

  /// Creates a community and returns its id.
  static Future<int> create(
    String name,
    String description,
    List<int> memberIds,
  ) async {
    final r = await ApiService.postJson('/communities', {
      'name': name,
      'description': description,
      'memberIds': memberIds,
    }, token: _token);
    return (r['id'] as num).toInt();
  }

  /// Is the signed-in member an admin (can create communities, add numbers)?
  static Future<bool> isAdmin() async {
    final r = await ApiService.getJson('/communities/me', token: _token);
    return r['isAdmin'] == true;
  }

  static Future<CommunityDetails> details(int id) async =>
      CommunityDetails.fromJson(
        await ApiService.getJson('/communities/$id', token: _token),
      );

  static Future<void> addMembers(int id, List<int> userIds) async {
    await ApiService.postJson('/communities/$id/members', {
      'userIds': userIds,
    }, token: _token);
  }

  /// Admin only: lets a member chat, or stops it.
  /// Admin only: sets the group picture ([imageUrl] is a path from the upload
  /// call), or removes it when null.
  static Future<void> setImage(int id, String? imageUrl) async {
    await ApiService.postJson('/communities/$id/image', {
      'imageUrl': imageUrl,
    }, token: _token);
  }

  /// Admin only: makes [theme] the look of the chat for every member, or
  /// lets each member use their own again when null.
  static Future<void> setTheme(int id, Map<String, int>? theme) async {
    await ApiService.postJson(
      '/communities/$id/theme',
      theme ?? {'reset': true},
      token: _token,
    );
  }

  /// The member's own profile picture for the others to see ([imageUrl] is a
  /// path from the upload call), or removes it when null.
  static Future<void> setProfilePhoto(String? imageUrl) async {
    await ApiService.postJson('/communities/profile-photo', {
      'imageUrl': imageUrl,
    }, token: _token);
  }

  static Future<void> setChat(int id, int userId, bool allowed) async {
    await ApiService.postJson('/communities/$id/members/$userId/chat', {
      'allowed': allowed,
    }, token: _token);
  }

  /// Admin only: adds members by mobile (WhatsApp) number, one or many.
  static Future<AddNumbersResult> addNumbers(int id, String numbers) async {
    final r = await ApiService.postJson('/communities/$id/members', {
      'phones': numbers,
    }, token: _token);
    int count(String key) {
      final v = r[key];
      return v is List ? v.length : (v as num? ?? 0).toInt();
    }

    // A server from before this feature answers without "invited".
    if (r['invited'] == null) {
      throw ApiException('Restart the server and try again');
    }
    return AddNumbersResult(
      count('added'),
      count('already'),
      count('invited') + count('pending'),
    );
  }

  /// Cancels a number that has not registered yet.
  static Future<void> removeInvite(int id, String phone) async {
    await ApiService.deleteJson(
      '/communities/$id/invites/$phone',
      token: _token,
    );
  }

  /// Removes a member, or lets the member leave (their own id).
  static Future<void> removeMember(int id, int userId) async {
    await ApiService.deleteJson(
      '/communities/$id/members/$userId',
      token: _token,
    );
  }

  static Future<void> delete(int id) async {
    await ApiService.deleteJson('/communities/$id', token: _token);
  }

  /// The ids of the registered members who own these phone numbers.
  static Future<Set<int>> matchContacts(List<String> phones) async {
    final r = await ApiService.postJson('/communities/match-contacts', {
      'phones': phones,
    }, token: _token);
    return {for (final id in r['userIds'] as List) (id as num).toInt()};
  }

  /// Admin only: user id -> 10 digit phone number, to search members by number.
  static Future<Map<int, String>> memberPhones() async {
    final list = await ApiService.getList(
      '/communities/member-phones',
      token: _token,
    );
    return {
      for (final j in list)
        ((j as Map<String, dynamic>)['userId'] as num).toInt():
            (j['phone'] as String? ?? '').replaceAll(RegExp(r'\D'), ''),
    };
  }

  /// Every member who can be added (the same list as the chats).
  static Future<List<MemberItem>> allMembers() async {
    final list = await ApiService.getList('/chats', token: _token);
    return [
      for (final j in list)
        MemberItem(
          ((j as Map<String, dynamic>)['userId'] as num).toInt(),
          j['name'] as String? ?? 'Member',
        ),
    ];
  }
}
