import 'package:flutter/material.dart';
import 'package:kopi_nusantara/data/coffe_data.dart';
import 'package:kopi_nusantara/providers/coffee_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/note_model.dart';
import '../providers/auth_provider.dart';
import '../services/local_storage_service.dart';

class NoteScreen extends StatefulWidget {
  const NoteScreen({super.key});

  @override
  State<NoteScreen> createState() => _NoteScreenState();
}

class _NoteScreenState extends State<NoteScreen> with WidgetsBindingObserver {
  final LocalStorageService _storage = LocalStorageService();

  List<NoteModel> _notes = [];
  bool _isLoading = true;
  bool _storageLoggedIn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadData();
    }
  }

  // Mengambil status sesi cadangan dan seluruh catatan bersama (dari semua user)
  Future<void> _loadData() async {
    final session = await _storage.getAuthSession();
    final loggedIn =
        session['isLoggedIn'] == true && session['isGuest'] == false;

    final notes = await _storage.getSharedNotes();

    if (!mounted) return;

    setState(() {
      _storageLoggedIn = loggedIn;
      _notes = notes;
      _isLoading = false;
    });
  }

  // Menyimpan catatan ke daftar bersama (1 catatan per user per kopi)
  Future<void> _saveNote(NoteModel note) async {
    final auth = context.read<AuthProvider>();
    final currentEmail = (auth.userEmail ?? '').trim().toLowerCase();

    final updated = List<NoteModel>.from(_notes);
    final normalizedTitle = note.title.trim().toLowerCase();

    final sameUserSameCoffeeIndex = updated.indexWhere((n) {
      final sameCoffee = n.title.trim().toLowerCase() == normalizedTitle;
      if (!sameCoffee) return false;
      if (currentEmail.isNotEmpty) {
        return n.isOwnedBy(currentEmail) || n.id == note.id;
      }
      return n.id == note.id;
    });

    if (sameUserSameCoffeeIndex != -1) {
      final previous = updated[sameUserSameCoffeeIndex];
      final mergedNote = note.copyWith(
        id: previous.id,
        authorEmail:
            currentEmail.isNotEmpty ? currentEmail : previous.authorEmail,
        replies: note.replies.isNotEmpty ? note.replies : previous.replies,
        likedBy: note.likedBy.isNotEmpty ? note.likedBy : previous.likedBy,
        likes: note.likedBy.isNotEmpty ? note.likedBy.length : previous.likes,
      );
      updated.removeAt(sameUserSameCoffeeIndex);
      updated.insert(0, mergedNote);
    } else {
      updated.insert(
        0,
        note.copyWith(
          authorEmail: currentEmail.isNotEmpty ? currentEmail : note.authorEmail,
        ),
      );
    }

    setState(() {
      _notes = updated;
    });

    await _storage.saveSharedNotes(_notes);
  }

  // Membuka halaman tambah atau edit catatan
  Future<void> _openNotePage({
    NoteModel? existingNote,
    String? initialTitle,
  }) async {
    final auth = context.read<AuthProvider>();
    final allowed = await auth.requireAuthenticated(
      context,
      coffeeName: initialTitle ?? existingNote?.title,
      message:
          'Masuk atau daftar akun terlebih dahulu untuk menulis atau mengedit catatan kopi.',
    );
    if (!allowed || !mounted) return;

    final currentEmail = (auth.userEmail ?? '').trim().toLowerCase();

    NoteModel? targetExisting = existingNote;
    if (targetExisting == null && initialTitle != null) {
      final normalizedTitle = initialTitle.trim().toLowerCase();
      for (final n in _notes) {
        if (n.title.trim().toLowerCase() == normalizedTitle &&
            currentEmail.isNotEmpty &&
            n.isOwnedBy(currentEmail)) {
          targetExisting = n;
          break;
        }
      }
    }

    final result = await Navigator.push<NoteModel>(
      context,
      MaterialPageRoute(
        builder: (context) => NoteEditorScreen(
          existingNote: targetExisting,
          initialTitle: initialTitle,
        ),
      ),
    );

    if (result != null) {
      await _saveNote(result);
    }
  }

  // Menghapus catatan
  Future<void> _deleteNote(String id) async {
    final auth = context.read<AuthProvider>();
    final allowed = await auth.requireAuthenticated(
      context,
      message:
          'Masuk atau daftar akun terlebih dahulu untuk menghapus catatan kopi.',
    );
    if (!allowed || !mounted) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Catatan'),
        content: const Text(
          'Apakah kamu yakin ingin menghapus catatan ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _notes.removeWhere((note) => note.id == id);
      });

      await _storage.saveSharedNotes(_notes);
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    return '$day/$month/$year';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isLoggedIn = auth.isAuthenticated || _storageLoggedIn;
    final currentEmail = (auth.userEmail ?? '').trim().toLowerCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Kopi'),
        actions: [
          if (isLoggedIn && !_isLoading)
            IconButton(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              tooltip: 'Muat ulang catatan',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : !isLoggedIn
              ? _buildLoginRequired()
              : _notes.isEmpty
                  ? _buildEmptyNotes()
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _notes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final note = _notes[index];
                        final authorLabel =
                            (note.authorName ?? '').trim().isNotEmpty
                                ? note.authorName!.trim()
                                : 'Penikmat Kopi';
                        final canEditOrDelete = currentEmail.isEmpty ||
                            note.authorEmail == null ||
                            note.isOwnedBy(currentEmail);

                        return Card(
                          elevation: 1.5,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            title: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    note.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      size: 16,
                                      color: Color(0xFFD9822B),
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      '${note.rating.toStringAsFixed(1)}/5',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  'Oleh $authorLabel • ${_noteRepliesSummary(note)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(note.content),
                                const SizedBox(height: 8),
                                Text(
                                  _formatDate(note.date),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                            onTap: canEditOrDelete
                                ? () => _openNotePage(existingNote: note)
                                : null,
                            trailing: canEditOrDelete
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                    onPressed: () => _deleteNote(note.id),
                                  )
                                : null,
                          ),
                        );
                      },
                    ),
      floatingActionButton: isLoggedIn && !_isLoading
          ? FloatingActionButton(
              onPressed: () => _openNotePage(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  String _noteRepliesSummary(NoteModel note) {
    final likesCount =
        note.likedBy.isNotEmpty ? note.likedBy.length : note.likes;
    return '$likesCount likes • ${note.replies.length} balasan';
  }

  // Tampilan jika belum login
  Widget _buildLoginRequired() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            const Text(
              'Login Diperlukan',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Silakan login atau daftar akun terlebih dahulu '
              'untuk membuat catatan kopi.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  await Navigator.pushNamed(context, '/login');
                  _loadData();
                },
                child: const Text('Login'),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () async {
                  await Navigator.pushNamed(context, '/register');
                  _loadData();
                },
                child: const Text('Register'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tampilan jika belum memiliki catatan
  Widget _buildEmptyNotes() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.note_alt_outlined,
              size: 64,
              color: Theme.of(context)
                  .colorScheme
                  .primary
                  .withValues(alpha: 0.6),
            ),
            const SizedBox(height: 12),
            const Text(
              'Belum ada catatan kopi',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tekan tombol + untuk menyimpan catatan '
              'rasa atau resep seduhan favorit Anda.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

List<String> _getAvailableCoffeeNames(BuildContext context) {
  final providerCoffees = context.read<CoffeeProvider>().coffees;
  final sourceList = providerCoffees.isNotEmpty ? providerCoffees : coffeeList;

  return <String>{
    for (final item in sourceList)
      if (item.name.trim().isNotEmpty) item.name.trim(),
  }.toList();
}

// ==========================================
// HALAMAN EDITOR CATATAN KOPI
// ==========================================

class NoteEditorScreen extends StatefulWidget {
  final NoteModel? existingNote;
  final String? initialTitle;

  const NoteEditorScreen({
    super.key,
    this.existingNote,
    this.initialTitle,
  });

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final LocalStorageService _storage = LocalStorageService();

  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late double _selectedRating;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _titleController = TextEditingController(
      text: widget.existingNote?.title ?? widget.initialTitle ?? '',
    );

    _contentController = TextEditingController(
      text: widget.existingNote?.content ?? '',
    );

    _selectedRating = widget.existingNote?.rating ?? 5.0;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  String? _findMatchingCoffeeName(BuildContext context, String rawInput) {
    final normalizedInput = rawInput.trim().toLowerCase();
    if (normalizedInput.isEmpty) return null;

    final availableNames = _getAvailableCoffeeNames(context);
    for (final name in availableNames) {
      if (name.toLowerCase() == normalizedInput) {
        return name;
      }
    }
    return null;
  }

  Future<String?> _resolveUserAvatar(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final photoPath = (auth.userPhotoPath ?? '').trim();
    if (photoPath.isNotEmpty && photoPath.toLowerCase() != 'null') {
      return photoPath;
    }

    final fromStorage = await _storage.getUserPhotoPath(userEmail: auth.userEmail);
    if (fromStorage != null && fromStorage.trim().isNotEmpty) {
      return fromStorage.trim();
    }

    final prefs = await SharedPreferences.getInstance();
    final email = (auth.userEmail ?? '').trim().toLowerCase();
    final keySuffix = email.isNotEmpty ? '_$email' : '';
    final keys = [
      'profile_avatar$keySuffix',
      'user_avatar$keySuffix',
      'avatar_path$keySuffix',
      'profile_image$keySuffix',
      'photo_base64$keySuffix',
      'profile_avatar',
      'user_avatar',
      'avatar_path',
      'profile_image',
    ];
    for (final key in keys) {
      final value = prefs.getString(key);
      if (value != null && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return widget.existingNote?.authorAvatar;
  }

  void _showMessage(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _save() async {
    if (_isSaving) return;

    final rawTitle = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (rawTitle.isEmpty) {
      _showMessage('Kopi wajib diisi');
      return;
    }

    final matchedTitle = _findMatchingCoffeeName(context, rawTitle);
    if (matchedTitle == null) {
      _showMessage('Hanya kopi yang terdaftar yang bisa dicatat');
      return;
    }

    if (content.isEmpty) {
      _showMessage('Catatan rasa / seduhan wajib diisi');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final auth = context.read<AuthProvider>();
    final avatar = await _resolveUserAvatar(context);
    final now = DateTime.now();

    final existing = widget.existingNote;
    final currentEmail = (auth.userEmail ?? '').trim().toLowerCase();
    final note = NoteModel(
      id: existing?.id ?? now.millisecondsSinceEpoch.toString(),
      title: matchedTitle,
      content: content,
      date: now,
      rating: _selectedRating,
      authorName: auth.userName ?? existing?.authorName ?? 'Penikmat Kopi',
      authorEmail: currentEmail.isNotEmpty ? currentEmail : existing?.authorEmail,
      authorAvatar: avatar,
      replies: existing?.replies ?? const [],
      likedBy: existing?.likedBy ?? const [],
      likes: existing?.likes ?? 0,
    );

    if (!mounted) return;
    Navigator.pop(context, note);
  }

  Widget _buildRatingButtons() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD7C7B8)),
      ),
      child: Row(
        children: [
          ...List.generate(5, (index) {
            final starValue = (index + 1).toDouble();
            final isSelected = _selectedRating >= starValue;
            return IconButton(
              onPressed: () {
                setState(() {
                  _selectedRating = starValue;
                });
              },
              icon: Icon(
                isSelected ? Icons.star_rounded : Icons.star_outline_rounded,
                color: const Color(0xFFD9822B),
                size: 30,
              ),
              tooltip: 'Rating ${starValue.toInt()}',
            );
          }),
          const Spacer(),
          Text(
            '${_selectedRating.toStringAsFixed(1)}/5',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Color(0xFF2B1B15),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingNote != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? 'Edit Catatan' : 'Tambah Catatan',
        ),
        actions: [
          IconButton(
            onPressed: _save,
            icon: const Icon(Icons.save),
            tooltip: 'Simpan',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Nama Kopi',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            _CoffeeNameAutocompleteField(
              controller: _titleController,
              initialValue: _titleController.text,
            ),
            const SizedBox(height: 20),
            const Text(
              'Catatan Rasa / Seduhan',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _contentController,
              maxLines: 8,
              decoration: const InputDecoration(
                hintText:
                    'Tuliskan rasa kopi, aroma, tingkat keasaman, '
                    'metode seduhan, atau pengalaman Anda...',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Rating Kopi',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            _buildRatingButtons(),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('Simpan Catatan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoffeeNameAutocompleteField extends StatelessWidget {
  const _CoffeeNameAutocompleteField({
    required this.controller,
    this.initialValue = '',
  });

  final TextEditingController controller;
  final String initialValue;

  @override
  Widget build(BuildContext context) {
    final options = _getAvailableCoffeeNames(context);

    return Autocomplete<String>(
      initialValue: TextEditingValue(text: initialValue),
      optionsBuilder: (TextEditingValue textEditingValue) {
        final query = textEditingValue.text.trim().toLowerCase();
        if (query.isEmpty) {
          return options;
        }
        return options.where(
          (option) => option.toLowerCase().contains(query),
        );
      },
      onSelected: (String selection) {
        controller.text = selection;
        controller.selection = TextSelection.fromPosition(
          TextPosition(offset: selection.length),
        );
      },
      fieldViewBuilder: (
        BuildContext fieldContext,
        TextEditingController textEditingController,
        FocusNode focusNode,
        VoidCallback onFieldSubmitted,
      ) {
        if (controller.text.isNotEmpty &&
            textEditingController.text != controller.text) {
          textEditingController.text = controller.text;
        }

        return TextField(
          controller: textEditingController,
          focusNode: focusNode,
          onChanged: (value) {
            controller.text = value;
          },
          onSubmitted: (_) => onFieldSubmitted(),
          decoration: const InputDecoration(
            hintText: 'Ketik atau pilih nama kopi dari daftar...',
            helperText: 'Hanya kopi yang terdaftar yang bisa dicatat',
            prefixIcon: Icon(Icons.coffee),
            border: OutlineInputBorder(),
          ),
        );
      },
      optionsViewBuilder: (
        BuildContext viewContext,
        AutocompleteOnSelected<String> onSelected,
        Iterable<String> matchingOptions,
      ) {
        final list = matchingOptions.toList();
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFE5D7C5)),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: list.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'Hanya kopi yang terdaftar yang bisa dicatat',
                        style: TextStyle(color: Color(0xFF6B5347)),
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: list.length,
                      itemBuilder: (context, index) {
                        final option = list[index];
                        return ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.local_cafe_outlined,
                            size: 18,
                            color: Color(0xFF4B2818),
                          ),
                          title: Text(
                            option,
                            style: const TextStyle(color: Color(0xFF2B1B15)),
                          ),
                          onTap: () => onSelected(option),
                        );
                      },
                    ),
            ),
          ),
        );
      },
    );
  }
}