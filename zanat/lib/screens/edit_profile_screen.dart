import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/theme/app_colors.dart';
import '../services/user_store.dart';
import '../widgets/app_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/user_avatar.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController(text: UserStore.instance.fullName);
  final _phone = TextEditingController(text: UserStore.instance.phone);
  final _picker = ImagePicker();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    UserStore.instance.updateProfile(
      fullName: _name.text.trim(),
      phone: _phone.text.trim(),
    );
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profil je sačuvan.')));
    Navigator.pop(context);
  }

  Future<void> _pick(ImageSource source) async {
    setState(() => _busy = true);
    try {
      // Smanjujemo sliku pre čuvanja: ~512 px, JPEG kvalitet 75.
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final ok = UserStore.instance.setPhoto(bytes);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'Slika je sačuvana.' : 'Slika je prevelika, izaberi manju.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Slika nije mogla da se učita.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showPhotoOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Slikaj kamerom'),
              onTap: () {
                Navigator.pop(ctx);
                _pick(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Izaberi iz galerije'),
              onTap: () {
                Navigator.pop(ctx);
                _pick(ImageSource.gallery);
              },
            ),
            if (UserStore.instance.photoBytes != null)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.error,
                ),
                title: const Text(
                  'Ukloni sliku',
                  style: TextStyle(color: AppColors.error),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  UserStore.instance.removePhoto();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lični podaci')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Center(
            child: ListenableBuilder(
              listenable: UserStore.instance,
              builder: (context, _) {
                final u = UserStore.instance;
                return GestureDetector(
                  onTap: _busy ? null : _showPhotoOptions,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      UserAvatar(
                        name: u.fullName,
                        bytes: u.photoBytes,
                        radius: 48,
                        fontSize: 26,
                      ),
                      if (_busy)
                        const CircularProgressIndicator(color: Colors.white),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.photo_camera,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'Dodirni sliku da je promeniš',
              style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 22),
          Form(
            key: _formKey,
            child: Column(
              children: [
                AppTextField(
                  label: 'Ime i prezime',
                  hint: 'Ana Jovanović',
                  controller: _name,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Unesi ime i prezime'
                      : null,
                ),
                const SizedBox(height: 17),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'E-mail adresa',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      initialValue: UserStore.instance.email,
                      enabled: false,
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 17,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                AppTextField(
                  label: 'Broj telefona',
                  hint: '+381 64 123 4567',
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 25),
                PrimaryButton(label: 'Sačuvaj izmene', onPressed: _save),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
