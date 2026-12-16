import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/coffee_provider.dart';
import 'package:kopi_nusantara/screens/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();

  bool _isGuestMode(AuthProvider auth, CoffeeProvider coffeeProvider) {
    return auth.isGuest || !auth.isAuthenticated || coffeeProvider.isGuest;
  }

  // Mengubah string photoPath (base64 di Web) menjadi Uint8List
  Uint8List? _decodeWebImage(String photoData) {
    if (photoData.isEmpty) return null;
    try {
      return base64Decode(photoData);
    } catch (_) {
      return null;
    }
  }

  // Memilih foto dari Galeri atau Kamera (mendukung Web & Mobile)
  Future<({String storedValue, Uint8List? webBytes})?> _pickProfilePhoto(
      BuildContext context,
      ImageSource source,
      String userId,
      ) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 80,
      );

      if (pickedFile == null) return null;

      final Uint8List bytes = await pickedFile.readAsBytes();
      if (bytes.isEmpty) return null;

      // Jika berjalan di Flutter Web (browser), simpan sebagai Base64 dan tampilkan dengan Image.memory
      if (kIsWeb) {
        final String base64Photo = base64Encode(bytes);
        return (storedValue: base64Photo, webBytes: bytes);
      }

      // Jika berjalan di Android / iOS, simpan ke direktori permanen aplikasi
      final directory = await getApplicationDocumentsDirectory();
      final savedPath = '${directory.path}/profile_$userId.jpg';
      final savedFile = File(savedPath);
      await savedFile.writeAsBytes(bytes, flush: true);

      PaintingBinding.instance.imageCache.clear();
      return (storedValue: savedPath, webBytes: null);
    } catch (e) {
      if (!context.mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih foto: $e')),
      );
      return null;
    }
  }

  // Modal pilihan Gallery / Camera di dalam Edit Profil
  void _showPhotoSourcePicker(
      BuildContext context,
      String userId,
      void Function(String newPath, Uint8List? newBytes) onSelected,
      ) {
    showModalBottomSheet(
      context: context,
      builder: (sheetCtx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text(
                  'Pilih Sumber Foto',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Galeri'),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  final result = await _pickProfilePhoto(
                    context,
                    ImageSource.gallery,
                    userId,
                  );
                  if (result != null) {
                    onSelected(result.storedValue, result.webBytes);
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Kamera'),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  final result = await _pickProfilePhoto(
                    context,
                    ImageSource.camera,
                    userId,
                  );
                  if (result != null) {
                    onSelected(result.storedValue, result.webBytes);
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // Dialog / Bottom Sheet Edit Profil (hanya untuk akun login)
  Future<void> _editProfile(
      BuildContext context,
      AuthProvider authProvider,
      CoffeeProvider coffeeProvider,
      ) async {
    if (_isGuestMode(authProvider, coffeeProvider)) return;

    final nameController = TextEditingController(
      text: authProvider.userName ?? '',
    );
    final usernameController = TextEditingController(
      text: authProvider.userUsername ?? '',
    );
    final bioController = TextEditingController(
      text: authProvider.userBio ?? '',
    );

    String selectedPhotoValue = authProvider.userPhotoPath ?? '';
    Uint8List? selectedWebBytes =
    kIsWeb ? _decodeWebImage(selectedPhotoValue) : null;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final bool hasWebPhoto = kIsWeb && selectedWebBytes != null;
            final bool hasMobilePhoto = !kIsWeb &&
                selectedPhotoValue.isNotEmpty &&
                File(selectedPhotoValue).existsSync();

            final userId =
            (authProvider.currentUser?['id'] ?? 'user').toString();

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Edit Profil',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Preview Foto Profil
                    GestureDetector(
                      onTap: () {
                        _showPhotoSourcePicker(
                          context,
                          userId,
                              (newPath, newBytes) {
                            setModalState(() {
                              selectedPhotoValue = newPath;
                              selectedWebBytes = newBytes;
                            });
                          },
                        );
                      },
                      child: ClipOval(
                        child: Container(
                          width: 110,
                          height: 110,
                          color: Colors.brown.shade100,
                          child: hasWebPhoto
                              ? Image.memory(
                            selectedWebBytes!,
                            fit: BoxFit.cover,
                          )
                              : hasMobilePhoto
                              ? Image.file(
                            File(selectedPhotoValue),
                            fit: BoxFit.cover,
                          )
                              : const Icon(
                            Icons.camera_alt,
                            size: 35,
                            color: Colors.brown,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    TextButton(
                      onPressed: () {
                        _showPhotoSourcePicker(
                          context,
                          userId,
                              (newPath, newBytes) {
                            setModalState(() {
                              selectedPhotoValue = newPath;
                              selectedWebBytes = newBytes;
                            });
                          },
                        );
                      },
                      child: const Text('Ubah Foto Profil'),
                    ),

                    const SizedBox(height: 16),

                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap',
                        prefixIcon: Icon(Icons.person),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: usernameController,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        prefixIcon: Icon(Icons.alternate_email),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: bioController,
                      maxLines: 3,
                      maxLength: 150,
                      decoration: const InputDecoration(
                        labelText: 'Bio',
                        hintText: 'Ceritakan sedikit tentang diri Anda...',
                        prefixIcon: Icon(Icons.edit_note),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 18),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (nameController.text.trim().isEmpty ||
                              usernameController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Nama dan username tidak boleh kosong.',
                                ),
                              ),
                            );
                            return;
                          }

                          final error = await authProvider.updateProfile(
                            fullName: nameController.text,
                            username: usernameController.text,
                            bio: bioController.text,
                            photoPath: selectedPhotoValue,
                          );

                          if (!context.mounted) return;

                          if (error != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(error)),
                            );
                          } else {
                            Navigator.pop(sheetContext);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Profil berhasil diperbarui.'),
                              ),
                            );
                          }
                        },
                        child: const Text('Simpan Perubahan'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    usernameController.dispose();
    bioController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final coffeeProvider = context.watch<CoffeeProvider>();

    final isGuest = _isGuestMode(authProvider, coffeeProvider);
    final displayName = isGuest
        ? 'Pengguna Tamu'
        : (authProvider.userName?.trim().isNotEmpty == true
        ? authProvider.userName!
        : 'Penikmat Kopi');
    final username = isGuest
        ? 'tamu'
        : (authProvider.userUsername?.trim().isNotEmpty == true
        ? authProvider.userUsername!
        : 'penikmat_kopi');
    final bio = isGuest ? '' : (authProvider.userBio ?? '');
    final photoValue = isGuest ? '' : (authProvider.userPhotoPath ?? '');
    final int favoriteCount =
    isGuest ? 0 : coffeeProvider.favoriteCoffees.length;

    final Uint8List? webPhotoBytes =
    (!isGuest && kIsWeb) ? _decodeWebImage(photoValue) : null;
    final bool hasWebPhoto = !isGuest && kIsWeb && webPhotoBytes != null;
    final bool hasMobilePhoto = !isGuest &&
        !kIsWeb &&
        photoValue.isNotEmpty &&
        File(photoValue).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: Text(isGuest ? 'Profil' : username),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              ClipOval(
                child: Container(
                  width: 86,
                  height: 86,
                  color: Colors.brown.shade100,
                  child: hasWebPhoto
                      ? Image.memory(
                    webPhotoBytes!,
                    fit: BoxFit.cover,
                  )
                      : hasMobilePhoto
                      ? Image.file(
                    File(photoValue),
                    fit: BoxFit.cover,
                  )
                      : const Icon(
                    Icons.person,
                    size: 48,
                    color: Colors.brown,
                  ),
                ),
              ),
              const SizedBox(width: 28),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _profileStat(
                      favoriteCount.toString(),
                      'Favorit',
                    ),
                    _profileStat(
                      isGuest ? 'Tamu' : 'Aktif',
                      'Status',
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            displayName,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (!isGuest) ...[
            Text(
              '@$username',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 8),
            Text(bio.isNotEmpty ? bio : 'Belum ada bio.'),
            const SizedBox(height: 5),
            Text(
              authProvider.userEmail ?? '',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  _editProfile(context, authProvider, coffeeProvider);
                },
                child: const Text('Edit Profil'),
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            const Text(
              'Anda masuk sebagai Tamu. Masuk atau daftar untuk menggunakan fitur profil.',
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LoginScreen(),
                  ),
                );
              },
              child: const Text('Masuk / Daftar Akun'),
            ),
          ],
          const SizedBox(height: 25),
          const Divider(),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.grid_on),
              SizedBox(width: 10),
              Text(
                'Koleksi Kopi Favorit',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            '$favoriteCount kopi tersimpan',
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 25),
          if (!isGuest)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await authProvider.logout();
                  if (!context.mounted) return;
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LoginScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.logout),
                label: const Text('Keluar (Logout)'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _profileStat(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(label),
      ],
    );
  }
}