import 'dart:convert';

class NoteReply {
  final String id;
  final String authorName;
  final String? authorEmail;
  final String content;
  final DateTime date;
  final String? authorAvatar;

  const NoteReply({
    required this.id,
    required this.authorName,
    this.authorEmail,
    required this.content,
    required this.date,
    this.authorAvatar,
  });

  static String? sanitizeEmail(dynamic rawEmail) {
    if (rawEmail == null) return null;
    final cleaned = rawEmail.toString().trim().toLowerCase();
    if (cleaned.isEmpty || cleaned == 'null') {
      return null;
    }
    return cleaned;
  }

  static String? sanitizeAvatar(dynamic rawAvatar) {
    if (rawAvatar == null) return null;
    final cleaned = rawAvatar.toString().trim();
    if (cleaned.isEmpty || cleaned.toLowerCase() == 'null') {
      return null;
    }
    return cleaned;
  }

  NoteReply copyWith({
    String? id,
    String? authorName,
    String? authorEmail,
    String? content,
    DateTime? date,
    String? authorAvatar,
  }) {
    return NoteReply(
      id: id ?? this.id,
      authorName: authorName ?? this.authorName,
      authorEmail:
      authorEmail != null ? sanitizeEmail(authorEmail) : this.authorEmail,
      content: content ?? this.content,
      date: date ?? this.date,
      authorAvatar:
      authorAvatar != null ? sanitizeAvatar(authorAvatar) : this.authorAvatar,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'authorName': authorName,
      'authorEmail': sanitizeEmail(authorEmail),
      'content': content,
      'date': date.toIso8601String(),
      'authorAvatar': sanitizeAvatar(authorAvatar),
    };
  }

  String toJson() => jsonEncode(toMap());

  factory NoteReply.fromMap(Map<String, dynamic> map) {
    final rawDate = map['date'];
    DateTime? parsedDate;
    if (rawDate is DateTime) {
      parsedDate = rawDate;
    } else if (rawDate != null) {
      parsedDate = DateTime.tryParse(rawDate.toString());
    }

    final rawAuthor = (map['authorName'] ?? '').toString().trim();
    final cleanedAuthor =
    (rawAuthor.isEmpty || rawAuthor.toLowerCase() == 'null')
        ? 'Penikmat Kopi'
        : rawAuthor;

    return NoteReply(
      id: (map['id'] ?? '').toString().trim(),
      authorName: cleanedAuthor,
      authorEmail: sanitizeEmail(map['authorEmail']),
      content: (map['content'] ?? '').toString().trim(),
      date: parsedDate ?? DateTime.now(),
      authorAvatar: sanitizeAvatar(map['authorAvatar']),
    );
  }

  factory NoteReply.fromJson(String source) {
    final decoded = jsonDecode(source);
    if (decoded is Map<String, dynamic>) {
      return NoteReply.fromMap(decoded);
    }
    if (decoded is Map) {
      return NoteReply.fromMap(Map<String, dynamic>.from(decoded));
    }
    return NoteReply.fromMap(const {});
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NoteReply &&
        other.id == id &&
        other.authorName == authorName &&
        other.authorEmail == authorEmail &&
        other.content == content &&
        other.date == date &&
        other.authorAvatar == authorAvatar;
  }

  @override
  int get hashCode => Object.hash(
    id,
    authorName,
    authorEmail,
    content,
    date,
    authorAvatar,
  );
}

class NoteModel {
  final String id;
  final String title;
  final String content;
  final DateTime date;
  final double rating;
  final String? authorName;
  final String? authorEmail;
  final String? authorAvatar;
  final List<NoteReply> replies;
  final List<String> likedBy;
  final int likes;

  const NoteModel({
    required this.id,
    required this.title,
    required this.content,
    required this.date,
    this.rating = 5.0,
    this.authorName,
    this.authorEmail,
    this.authorAvatar,
    this.replies = const [],
    this.likedBy = const [],
    this.likes = 0,
  });

  static double sanitizeRating(dynamic rawRating, {double fallback = 5.0}) {
    double parsed = fallback;
    if (rawRating is num) {
      parsed = rawRating.toDouble();
    } else if (rawRating != null) {
      parsed = double.tryParse(rawRating.toString().replaceAll(',', '.')) ??
          fallback;
    }
    if (!parsed.isFinite) {
      parsed = fallback;
    }
    return parsed.clamp(1.0, 5.0);
  }

  static String? sanitizeAuthor(dynamic rawAuthor) {
    if (rawAuthor == null) return null;
    final cleaned = rawAuthor.toString().trim();
    if (cleaned.isEmpty || cleaned.toLowerCase() == 'null') {
      return null;
    }
    return cleaned;
  }

  static String? sanitizeEmail(dynamic rawEmail) {
    if (rawEmail == null) return null;
    final cleaned = rawEmail.toString().trim().toLowerCase();
    if (cleaned.isEmpty || cleaned == 'null') {
      return null;
    }
    return cleaned;
  }

  static String? sanitizeAvatar(dynamic rawAvatar) {
    if (rawAvatar == null) return null;
    final cleaned = rawAvatar.toString().trim();
    if (cleaned.isEmpty || cleaned.toLowerCase() == 'null') {
      return null;
    }
    return cleaned;
  }

  static List<NoteReply> sanitizeReplies(dynamic rawReplies) {
    if (rawReplies is! List) return const [];
    final result = <NoteReply>[];
    for (final item in rawReplies) {
      if (item is Map<String, dynamic>) {
        result.add(NoteReply.fromMap(item));
      } else if (item is Map) {
        result.add(NoteReply.fromMap(Map<String, dynamic>.from(item)));
      }
    }
    return result;
  }

  static List<String> sanitizeLikedBy(dynamic rawLikedBy) {
    if (rawLikedBy is! List) return const [];
    final seen = <String>{};
    final result = <String>[];
    for (final item in rawLikedBy) {
      final key = (item ?? '').toString().trim().toLowerCase();
      if (key.isNotEmpty && seen.add(key)) {
        result.add(key);
      }
    }
    return result;
  }

  static int sanitizeLikes(dynamic rawLikes, {List<String>? likedByList}) {
    if (likedByList != null && likedByList.isNotEmpty) {
      return likedByList.length;
    }
    int parsed = 0;
    if (rawLikes is int) {
      parsed = rawLikes;
    } else if (rawLikes is num) {
      parsed = rawLikes.toInt();
    } else if (rawLikes != null) {
      parsed = int.tryParse(rawLikes.toString()) ?? 0;
    }
    return parsed < 0 ? 0 : parsed;
  }

  bool isOwnedBy(String? email) {
    final normalized = sanitizeEmail(email);
    final owner = sanitizeEmail(authorEmail);
    if (normalized == null || owner == null) return false;
    return normalized == owner;
  }

  bool isLikedBy(String? userKey) {
    final normalized = (userKey ?? '').trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return likedBy.contains(normalized);
  }

  NoteModel toggleLike(String? userKey) {
    final normalized = (userKey ?? '').trim().toLowerCase();
    if (normalized.isEmpty) return this;

    final updatedLikedBy = List<String>.from(likedBy);
    if (updatedLikedBy.contains(normalized)) {
      updatedLikedBy.remove(normalized);
    } else {
      updatedLikedBy.add(normalized);
    }

    return copyWith(
      likedBy: updatedLikedBy,
      likes: updatedLikedBy.length,
    );
  }

  NoteModel copyWith({
    String? id,
    String? title,
    String? content,
    DateTime? date,
    double? rating,
    String? authorName,
    String? authorEmail,
    String? authorAvatar,
    List<NoteReply>? replies,
    List<String>? likedBy,
    int? likes,
  }) {
    final nextLikedBy =
    likedBy != null ? sanitizeLikedBy(likedBy) : this.likedBy;
    final nextLikes = likedBy != null
        ? nextLikedBy.length
        : (likes != null ? sanitizeLikes(likes) : this.likes);

    return NoteModel(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      date: date ?? this.date,
      rating: rating != null
          ? sanitizeRating(rating, fallback: this.rating)
          : this.rating,
      authorName:
      authorName != null ? sanitizeAuthor(authorName) : this.authorName,
      authorEmail:
      authorEmail != null ? sanitizeEmail(authorEmail) : this.authorEmail,
      authorAvatar:
      authorAvatar != null ? sanitizeAvatar(authorAvatar) : this.authorAvatar,
      replies: replies ?? this.replies,
      likedBy: nextLikedBy,
      likes: nextLikes,
    );
  }

  Map<String, dynamic> toMap() {
    final cleanedAuthor = sanitizeAuthor(authorName);
    final cleanedEmail = sanitizeEmail(authorEmail);
    final cleanedAvatar = sanitizeAvatar(authorAvatar);
    final cleanedLikedBy = sanitizeLikedBy(likedBy);
    final effectiveLikes =
    cleanedLikedBy.isNotEmpty ? cleanedLikedBy.length : sanitizeLikes(likes);

    return {
      'id': id,
      'title': title,
      'content': content,
      'date': date.toIso8601String(),
      'rating': sanitizeRating(rating),
      'authorName': cleanedAuthor,
      'authorEmail': cleanedEmail,
      'authorAvatar': cleanedAvatar,
      'replies': replies.map((r) => r.toMap()).toList(),
      'likedBy': cleanedLikedBy,
      'likes': effectiveLikes,
    };
  }

  String toJson() => jsonEncode(toMap());

  factory NoteModel.fromMap(Map<String, dynamic> map) {
    final rawDate = map['date'];
    DateTime? parsedDate;
    if (rawDate is DateTime) {
      parsedDate = rawDate;
    } else if (rawDate != null) {
      parsedDate = DateTime.tryParse(rawDate.toString());
    }

    final parsedLikedBy = sanitizeLikedBy(map['likedBy']);
    final parsedLikes = sanitizeLikes(
      map['likes'],
      likedByList: map.containsKey('likedBy') ? parsedLikedBy : null,
    );

    return NoteModel(
      id: (map['id'] ?? '').toString().trim(),
      title: (map['title'] ?? '').toString().trim(),
      content: (map['content'] ?? '').toString().trim(),
      date: parsedDate ?? DateTime.now(),
      rating: sanitizeRating(map['rating']),
      authorName: sanitizeAuthor(map['authorName']),
      authorEmail: sanitizeEmail(map['authorEmail']),
      authorAvatar: sanitizeAvatar(map['authorAvatar']),
      replies: sanitizeReplies(map['replies']),
      likedBy: parsedLikedBy,
      likes: parsedLikes,
    );
  }

  factory NoteModel.fromJson(String source) {
    final decoded = jsonDecode(source);
    if (decoded is Map<String, dynamic>) {
      return NoteModel.fromMap(decoded);
    }
    if (decoded is Map) {
      return NoteModel.fromMap(Map<String, dynamic>.from(decoded));
    }
    return NoteModel.fromMap(const {});
  }

  @override
  String toString() {
    return 'NoteModel(id: $id, title: $title, rating: $rating, authorName: $authorName, authorEmail: $authorEmail, replies: ${replies.length}, likes: $likes)';
  }

  static bool _listEquals<T>(List<T> a, List<T> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NoteModel &&
        other.id == id &&
        other.title == title &&
        other.content == content &&
        other.date == date &&
        other.rating == rating &&
        other.authorName == authorName &&
        other.authorEmail == authorEmail &&
        other.authorAvatar == authorAvatar &&
        other.likes == likes &&
        _listEquals(other.likedBy, likedBy) &&
        _listEquals(other.replies, replies);
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    content,
    date,
    rating,
    authorName,
    authorEmail,
    authorAvatar,
    likes,
    Object.hashAll(likedBy),
    Object.hashAll(replies),
  );
}