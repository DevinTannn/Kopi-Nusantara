import 'dart:convert';
import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kopi_nusantara/models/coffe_model.dart';
import 'package:kopi_nusantara/models/note_model.dart';
import 'package:kopi_nusantara/providers/auth_provider.dart';
import 'package:kopi_nusantara/providers/coffee_provider.dart';
import 'package:kopi_nusantara/screens/note_screen.dart';
import 'package:kopi_nusantara/services/local_storage_service.dart';
import 'package:provider/provider.dart';

class DetailScreen extends StatefulWidget {
  final Coffee coffee;

  const DetailScreen({
    super.key,
    required this.coffee,
  });

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final LocalStorageService _storage = LocalStorageService();

  List<NoteModel> _coffeeNotes = [];
  bool _isLoadingNotes = true;

  String? _replyingToNoteId;
  final Set<String> _expandedReplyNoteIds = <String>{};

  final TextEditingController _replyController = TextEditingController();

  String? _activeUserEmail;
  String _activeUserName = 'Penikmat Kopi';
  String? _activeUserAvatar;

  @override
  void initState() {
    super.initState();
    _loadCoffeeNotes();
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Future<bool> _ensureAuthenticated(
      BuildContext context, {
        String? message,
      }) async {
    final auth = context.read<AuthProvider>();
    return auth.requireAuthenticated(
      context,
      coffeeName: widget.coffee.name,
      imageAsset: widget.coffee.image,
      message: message,
    );
  }

  // --- MEMUAT INFORMASI PROFIL PENGGUNA ---

  Future<void> _refreshUserProfileInfo() async {
    final auth = context.read<AuthProvider>();
    final session = await _storage.getAuthSession();

    final isGuest =
        auth.isGuest || !auth.isAuthenticated || (session['isGuest'] == true);

    if (isGuest) {
      _activeUserEmail = null;
      _activeUserName = 'Penikmat Kopi';
      _activeUserAvatar = null;
      return;
    }

    final email = (auth.userEmail ?? session['userEmail']?.toString() ?? '')
        .trim()
        .toLowerCase();

    String name =
    (auth.userName ?? session['userName']?.toString() ?? '').trim();

    if (name.isEmpty) {
      name = email.isNotEmpty ? email.split('@').first : 'Penikmat Kopi';
    }

    String? avatar = (auth.userPhotoPath ?? '').trim();

    if (avatar.isEmpty) {
      final fromStorage = await _storage.getUserPhotoPath(
        userEmail: email,
      );

      avatar = (fromStorage ?? '').trim();
    }

    _activeUserEmail = email.isNotEmpty ? email : null;
    _activeUserName = name;
    _activeUserAvatar = avatar.isNotEmpty ? avatar : null;
  }

  // --- MEMUAT CATATAN KOPI (SELURUH USER) ---

  Future<void> _loadCoffeeNotes() async {
    await _refreshUserProfileInfo();

    final allNotes = await _storage.getSharedNotes();
    final targetName = widget.coffee.name.trim().toLowerCase();
    final currentEmail = _activeUserEmail;

    final filtered = allNotes
        .where((note) => note.title.trim().toLowerCase() == targetName)
        .map((note) {
      final isCurrentUserNote = currentEmail != null &&
          currentEmail.isNotEmpty &&
          note.isOwnedBy(currentEmail);

      final syncedReplies = note.replies.map((reply) {
        final isCurrentUserReply = currentEmail != null &&
            currentEmail.isNotEmpty &&
            (reply.authorEmail ?? '').trim().toLowerCase() == currentEmail;

        if (isCurrentUserReply &&
            _activeUserAvatar != null &&
            _activeUserAvatar!.isNotEmpty) {
          return reply.copyWith(
            authorAvatar: _activeUserAvatar,
          );
        }

        return reply;
      }).toList();

      if (isCurrentUserNote &&
          _activeUserAvatar != null &&
          _activeUserAvatar!.isNotEmpty) {
        return note.copyWith(
          authorName: _activeUserName,
          authorAvatar: _activeUserAvatar,
          replies: syncedReplies,
        );
      }

      return note.copyWith(
        replies: syncedReplies,
      );
    }).toList();

    if (!mounted) return;

    setState(() {
      _coffeeNotes = filtered;
      _isLoadingNotes = false;
    });
  }

  // --- RATING ---

  NoteModel? _getCurrentUserNoteForCoffee() {
    final email = _activeUserEmail;
    if (email == null || email.isEmpty) return null;
    for (final note in _coffeeNotes) {
      if (note.isOwnedBy(email)) {
        return note;
      }
    }
    return null;
  }

  double _calculateAverageRating() {
    if (_coffeeNotes.isEmpty) return 0.0;

    final total = _coffeeNotes.fold<double>(
      0.0,
          (sum, item) => sum + item.rating,
    );

    return total / _coffeeNotes.length;
  }

  String _formatAverageRatingText() {
    final avg = _calculateAverageRating();
    final formatted = avg == 0.0 ? '0.0' : avg.toStringAsFixed(1);

    return '$formatted/5';
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    return '$day/$month/$year';
  }

  // --- MENULIS DAN MENGEDIT CATATAN ---

  Future<void> _handleWriteOrEditNote({
    NoteModel? existingNote,
  }) async {
    final allowed = await _ensureAuthenticated(
      context,
      message:
      'Masuk atau daftar akun terlebih dahulu untuk menulis catatan rasa kopi.',
    );
    if (!allowed) return;

    await _refreshUserProfileInfo();
    final email = _activeUserEmail;
    if (email == null || !mounted) return;

    final targetExisting = existingNote ?? _getCurrentUserNoteForCoffee();

    final savedNote = await Navigator.push<NoteModel>(
      context,
      MaterialPageRoute<NoteModel>(
        builder: (_) => NoteEditorScreen(
          existingNote: targetExisting,
          initialTitle: widget.coffee.name,
        ),
      ),
    );

    if (savedNote != null && mounted) {
      await _refreshUserProfileInfo();
      final activeEmail = _activeUserEmail;
      if (activeEmail == null) return;

      final enrichedNote = savedNote.copyWith(
        title: widget.coffee.name,
        authorName: _activeUserName,
        authorEmail: activeEmail,
        authorAvatar: _activeUserAvatar,
        replies: targetExisting?.replies ?? savedNote.replies,
        likedBy: targetExisting?.likedBy ?? savedNote.likedBy,
        likes: targetExisting?.likes ?? savedNote.likes,
      );

      final allNotes = await _storage.getSharedNotes();

      final existingIndex = allNotes.indexWhere(
            (note) => note.id == enrichedNote.id,
      );

      if (existingIndex != -1) {
        allNotes[existingIndex] = enrichedNote;
      } else {
        final sameUserSameCoffeeIndex = allNotes.indexWhere(
              (note) =>
          note.title.trim().toLowerCase() ==
              widget.coffee.name.trim().toLowerCase() &&
              note.isOwnedBy(activeEmail),
        );

        if (sameUserSameCoffeeIndex != -1) {
          allNotes[sameUserSameCoffeeIndex] = enrichedNote;
        } else {
          allNotes.insert(0, enrichedNote);
        }
      }

      await _storage.saveSharedNotes(allNotes);
      await _loadCoffeeNotes();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              targetExisting != null
                  ? 'Catatan untuk ${widget.coffee.name} diperbarui.'
                  : 'Catatan untuk ${widget.coffee.name} tersimpan.',
            ),
          ),
        );
      }
    }
  }

  // --- MENGHAPUS CATATAN ---

  Future<void> _deleteNote(NoteModel noteToDelete) async {
    final allowed = await _ensureAuthenticated(
      context,
      message:
      'Masuk atau daftar akun terlebih dahulu untuk menghapus catatan rasa kopi.',
    );
    if (!allowed || !mounted) return;

    await _refreshUserProfileInfo();
    final email = _activeUserEmail;
    if (email == null || !noteToDelete.isOwnedBy(email)) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Catatan Rasa'),
        content: Text(
          'Hapus catatan rasa untuk ${widget.coffee.name}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final allNotes = await _storage.getSharedNotes();
    allNotes.removeWhere((note) => note.id == noteToDelete.id);

    await _storage.saveSharedNotes(allNotes);

    _expandedReplyNoteIds.remove(noteToDelete.id);

    if (_replyingToNoteId == noteToDelete.id) {
      _replyingToNoteId = null;
    }

    await _loadCoffeeNotes();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Catatan rasa dihapus.'),
        ),
      );
    }
  }

  // --- LIKE KOMENTAR ---

  Future<void> _toggleLike(NoteModel targetNote) async {
    final allowed = await _ensureAuthenticated(
      context,
      message:
      'Masuk atau daftar akun terlebih dahulu untuk menyukai komentar.',
    );
    if (!allowed) return;

    await _refreshUserProfileInfo();
    final userKey = _activeUserEmail ?? _activeUserName;
    if (userKey.trim().isEmpty) return;

    final allNotes = await _storage.getSharedNotes();
    final idx = allNotes.indexWhere((note) => note.id == targetNote.id);
    if (idx == -1) return;

    allNotes[idx] = allNotes[idx].toggleLike(userKey);

    await _storage.saveSharedNotes(allNotes);
    await _loadCoffeeNotes();
  }

  // --- MEMBALAS KOMENTAR ---

  Future<void> _submitReply(NoteModel targetNote) async {
    final allowed = await _ensureAuthenticated(
      context,
      message:
      'Masuk atau daftar akun terlebih dahulu untuk membalas komentar.',
    );
    if (!allowed) return;

    final text = _replyController.text.trim();

    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Balasan tidak boleh kosong.'),
        ),
      );
      return;
    }

    await _refreshUserProfileInfo();
    final email = _activeUserEmail;
    if (email == null) return;

    final newReply = NoteReply(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      authorName: _activeUserName,
      authorEmail: email,
      content: text,
      date: DateTime.now(),
      authorAvatar: _activeUserAvatar,
    );

    final allNotes = await _storage.getSharedNotes();
    final idx = allNotes.indexWhere((note) => note.id == targetNote.id);
    if (idx == -1) return;

    final updatedReplies = List<NoteReply>.from(
      allNotes[idx].replies,
    )..add(newReply);

    allNotes[idx] = allNotes[idx].copyWith(
      replies: updatedReplies,
    );

    await _storage.saveSharedNotes(allNotes);

    _replyController.clear();

    if (!mounted) return;

    setState(() {
      _replyingToNoteId = null;

      if (updatedReplies.length > 1) {
        _expandedReplyNoteIds.add(targetNote.id);
      }
    });

    await _loadCoffeeNotes();
  }

  // --- AVATAR PENGGUNA (AMAN UNTUK FLUTTER WEB & MOBILE) ---

  Widget _buildUserAvatar({
    required String displayName,
    String? avatarSource,
    double radius = 18,
  }) {
    final fallbackLetter = displayName.trim().isNotEmpty
        ? displayName.trim()[0].toUpperCase()
        : '?';

    Widget fallbackWidget() {
      return CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFE5E7EB),
        child: Text(
          fallbackLetter,
          style: TextStyle(
            fontSize: radius * 0.8,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF4B2818),
          ),
        ),
      );
    }

    final raw = (avatarSource ?? '').trim();

    if (raw.isEmpty) {
      return fallbackWidget();
    }

    final size = radius * 2;

    Widget framedImage(Widget child) {
      return ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: child,
        ),
      );
    }

    if (raw.startsWith('assets/')) {
      return framedImage(
        Image.asset(
          raw,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallbackWidget(),
        ),
      );
    }

    if (raw.startsWith('http://') ||
        raw.startsWith('https://') ||
        raw.startsWith('blob:')) {
      return framedImage(
        Image.network(
          raw,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallbackWidget(),
        ),
      );
    }

    if (raw.startsWith('data:image')) {
      try {
        final base64Part = raw.split(',').last;
        final bytes = base64Decode(base64Part);
        return framedImage(
          Image.memory(
            bytes,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallbackWidget(),
          ),
        );
      } catch (_) {
        return fallbackWidget();
      }
    }

    if (!raw.contains('/') && !raw.contains('\\') && raw.length > 120) {
      try {
        final bytes = base64Decode(raw);
        return framedImage(
          Image.memory(
            bytes,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallbackWidget(),
          ),
        );
      } catch (_) {
        return fallbackWidget();
      }
    }

    // `dart:io` File hanya boleh dipanggil di platform non-web (Android/iOS/Desktop)
    if (!kIsWeb) {
      try {
        final file = io.File(raw);
        if (file.existsSync()) {
          return framedImage(
            Image.file(
              file,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallbackWidget(),
            ),
          );
        }
      } catch (_) {
        return fallbackWidget();
      }
    }

    return fallbackWidget();
  }

  // --- ITEM KOMENTAR ---

  Widget _buildCommentItem(NoteModel note) {
    final displayAuthor =
    (note.authorName == null || note.authorName!.trim().isEmpty)
        ? 'Penikmat Kopi'
        : note.authorName!;

    final filledStars = note.rating.round().clamp(1, 5);
    final isReplyingHere = _replyingToNoteId == note.id;

    final userKey = _activeUserEmail ?? _activeUserName;
    final isLiked = note.isLikedBy(userKey);

    final displayLikesCount =
    note.likedBy.isNotEmpty ? note.likedBy.length : note.likes;

    final hasMultipleReplies = note.replies.length > 1;

    final isExpanded =
        !hasMultipleReplies || _expandedReplyNoteIds.contains(note.id);

    final canModifyNote = _activeUserEmail != null &&
        _activeUserEmail!.isNotEmpty &&
        note.isOwnedBy(_activeUserEmail);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE5D7C5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildUserAvatar(
                displayName: displayAuthor,
                avatarSource: note.authorAvatar,
                radius: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            displayAuthor,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2B1B15),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _formatDate(note.date),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF8D6E63),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: List.generate(5, (index) {
                        return Icon(
                          index < filledStars
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 15,
                          color: const Color(0xFFD9822B),
                        );
                      }),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      note.content,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: Color(0xFF3E2F29),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '$displayLikesCount likes',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B5347),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        InkWell(
                          onTap: () async {
                            final allowed = await _ensureAuthenticated(
                              context,
                              message:
                              'Masuk atau daftar akun terlebih dahulu untuk membalas komentar.',
                            );
                            if (!allowed || !mounted) return;
                            setState(() {
                              if (isReplyingHere) {
                                _replyingToNoteId = null;
                              } else {
                                _replyingToNoteId = note.id;
                                _replyController.clear();
                              }
                            });
                          },
                          child: const Text(
                            'Reply',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF4B2818),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (hasMultipleReplies)
                          InkWell(
                            onTap: () {
                              setState(() {
                                if (isExpanded) {
                                  _expandedReplyNoteIds.remove(note.id);
                                } else {
                                  _expandedReplyNoteIds.add(note.id);
                                }
                              });
                            },
                            child: Text(
                              isExpanded
                                  ? 'Tutup'
                                  : 'View (${note.replies.length})',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF8C6239),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        if (canModifyNote)
                          InkWell(
                            onTap: () => _handleWriteOrEditNote(
                              existingNote: note,
                            ),
                            child: const Text(
                              'Edit',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF4B2818),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        if (canModifyNote)
                          InkWell(
                            onTap: () => _deleteNote(note),
                            child: const Text(
                              'Hapus',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.red,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => _toggleLike(note),
                icon: Icon(
                  isLiked ? Icons.favorite : Icons.favorite_border,
                  size: 20,
                  color: isLiked ? Colors.red : const Color(0xFF6B5347),
                ),
                tooltip: isLiked ? 'Batal suka' : 'Suka komentar',
              ),
            ],
          ),

          // --- DAFTAR BALASAN ---

          if (note.replies.isNotEmpty && isExpanded) ...[
            const SizedBox(height: 10),
            Container(
              margin: const EdgeInsets.only(left: 28),
              padding: const EdgeInsets.only(left: 12),
              decoration: const BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: Color(0xFFD7C7B8),
                    width: 2,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: note.replies.map((reply) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildUserAvatar(
                          displayName: reply.authorName,
                          avatarSource: reply.authorAvatar,
                          radius: 14,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      reply.authorName,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF2B1B15),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _formatDate(reply.date),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF8D6E63),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                reply.content,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: Color(0xFF3E2F29),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],

          // --- INPUT BALASAN ---

          if (isReplyingHere) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _replyController,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: 'Balas komentar $displayAuthor...',
                        isDense: true,
                        filled: true,
                        fillColor: const Color(0xFFFAF6F0),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onSubmitted: (_) => _submitReply(note),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _submitReply(note),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4B2818),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Kirim'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --- TOMBOL CATATAN RASA ---

  Widget _buildNoteActionSection() {
    final existingNote = _getCurrentUserNoteForCoffee();

    if (existingNote == null) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () => _handleWriteOrEditNote(),
          icon: const Icon(Icons.edit_note),
          label: const Text('Tulis catatan rasa'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4B2818),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _handleWriteOrEditNote(
              existingNote: existingNote,
            ),
            icon: const Icon(Icons.edit),
            label: const Text('Edit catatan rasa'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4B2818),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton.icon(
          onPressed: () => _deleteNote(existingNote),
          icon: const Icon(
            Icons.delete_outline,
            color: Colors.red,
          ),
          label: const Text(
            'Hapus',
            style: TextStyle(color: Colors.red),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Colors.red),
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  // --- TAMPILAN DETAIL KOPI ---

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final coffeeProvider = context.watch<CoffeeProvider>();

    final isGuestMode =
        auth.isGuest || !auth.isAuthenticated || coffeeProvider.isGuest;

    final isFavorite = !isGuestMode && coffeeProvider.isFavorite(widget.coffee);

    final avgRating = _calculateAverageRating();
    final avgRatingText = _formatAverageRatingText();

    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F0),
      appBar: AppBar(
        title: const Text('Detail Kopi'),
        backgroundColor: const Color(0xFF4B2818),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- HEADER KOPI ---

            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF4B2818),
                    Color(0xFF2E1A12),
                  ],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 112,
                    height: 148,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE4D1BE),
                        width: 1.2,
                      ),
                    ),
                    child: Image.asset(
                      widget.coffee.image,
                      fit: BoxFit.contain,
                      alignment: Alignment.center,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: const Color(0xFFF6EFE6),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.coffee,
                            color: Color(0xFF4B2818),
                            size: 40,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.coffee.province.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                            color: Color(0xFFE6CCB2),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.coffee.name,
                          style: const TextStyle(
                            fontSize: 24,
                            height: 1.15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              size: 15,
                              color: Color(0xFFEDE0D4),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                widget.coffee.region,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFFEDE0D4),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Simpan Favorit',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF4B2818),
                        ),
                      ),
                      IconButton(
                        onPressed: () async {
                          final allowed = await _ensureAuthenticated(
                            context,
                            message:
                            'Masuk atau daftar akun terlebih dahulu untuk menyimpan kopi favorit.',
                          );
                          if (!allowed || !mounted) return;

                          await context.read<CoffeeProvider>().toggleFavorite(
                            widget.coffee,
                            isGuest: false,
                          );
                        },
                        icon: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          color:
                          isFavorite ? Colors.red : const Color(0xFF4B2818),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3EAE0),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'PROSES',
                                style: TextStyle(
                                    fontSize: 10, color: Color(0xFF8D6E63)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.coffee.process,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2B1B15),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'KETINGGIAN',
                                style: TextStyle(
                                    fontSize: 10, color: Color(0xFF8D6E63)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.coffee.altitude,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2B1B15),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'JENIS',
                                style: TextStyle(
                                    fontSize: 10, color: Color(0xFF8D6E63)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.coffee.variety,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2B1B15),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'KARAKTERISTIK',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                      color: Color(0xFF8C6239),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.coffee.description,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: Color(0xFF3E2F29),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'CATATAN RASA',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                      color: Color(0xFF8C6239),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.coffee.flavors.map((flavor) {
                      return Chip(
                        label: Text(flavor),
                        backgroundColor: const Color(0xFFEDE0D4),
                        side: BorderSide.none,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  _buildNoteActionSection(),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'KOMENTAR & RATING',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                          color: Color(0xFF8C6239),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3EAE0),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 18,
                              color: Color(0xFFD9822B),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$avgRatingText (${_coffeeNotes.length})',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2B1B15),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_isLoadingNotes)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (_coffeeNotes.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3EAE0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Rating rata-rata: $avgRatingText',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2B1B15),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Belum ada komentar untuk kopi ini. Tekan "Tulis catatan rasa" untuk memberi rating dan komentar pertama.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B5347),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      children: _coffeeNotes.map(_buildCommentItem).toList(),
                    ),
                  if (avgRating > 0) const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}