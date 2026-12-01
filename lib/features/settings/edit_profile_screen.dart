import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/data/finance_store.dart';
import '../../shared/widgets/app_toast.dart';
import '../../shared/widgets/user_avatar.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _jobController;
  late final TextEditingController _bioController;

  String? _avatarBase64;
  int? _avatarColorValue;
  bool _isSaving = false;

  static const _avatarColors = [
    0xFF0B8767, // Emerald
    0xFF11241E, // Forest Ink
    0xFF2563EB, // Royal Blue
    0xFF7C3AED, // Violet
    0xFFEA580C, // Warm Orange
    0xFFDB2777, // Berry
  ];

  @override
  void initState() {
    super.initState();
    final state = ref.read(financeProvider);
    _nameController = TextEditingController(text: state.userName);
    _emailController = TextEditingController(text: state.userEmail);
    _phoneController = TextEditingController(text: state.userPhone);
    _jobController = TextEditingController(text: state.userJob);
    _bioController = TextEditingController(text: state.userBio);
    _avatarBase64 = state.userAvatarBase64;
    _avatarColorValue = state.userAvatarColorValue;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _jobController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 82,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _avatarBase64 = base64Encode(bytes);
      });
    } catch (_) {
      if (!mounted) return;
      AppToast.show(
        context,
        message: 'Gagal memuat foto',
        subtitle: 'Coba pilih gambar lain (JPG/PNG)',
        type: AppToastType.danger,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      AppToast.show(
        context,
        message: 'Nama tidak boleh kosong',
        type: AppToastType.danger,
        duration: const Duration(seconds: 2),
      );
      return;
    }

    setState(() => _isSaving = true);
    await ref.read(financeProvider.notifier).updateProfile(
          userName: name,
          userEmail: _emailController.text,
          userPhone: _phoneController.text,
          userJob: _jobController.text,
          userBio: _bioController.text,
          userAvatarBase64: _avatarBase64,
          clearAvatar: _avatarBase64 == null,
          userAvatarColorValue: _avatarColorValue,
        );

    if (!mounted) return;
    AppToast.show(
      context,
      message: 'Profil diperbarui',
      subtitle: name,
      type: AppToastType.success,
      duration: const Duration(seconds: 1),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Diri & Profil'),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.md,
                  AppSpacing.screenHorizontal,
                  AppSpacing.xxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Avatar section
                    Center(
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: _pickPhoto,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                UserAvatar(
                                  name: _nameController.text,
                                  avatarBase64: _avatarBase64,
                                  colorValue: _avatarColorValue,
                                  size: 92,
                                  borderColor: theme.colorScheme.outline,
                                ),
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: theme.scaffoldBackgroundColor,
                                        width: 2.5,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.camera_alt_rounded,
                                      size: 16,
                                      color: theme.colorScheme.onPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TextButton.icon(
                                onPressed: _pickPhoto,
                                icon: const Icon(
                                  Icons.photo_library_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  _avatarBase64 != null
                                      ? 'Ganti Foto'
                                      : 'Unggah Foto',
                                ),
                              ),
                              if (_avatarBase64 != null) ...[
                                const SizedBox(width: AppSpacing.xs),
                                TextButton(
                                  onPressed: () {
                                    setState(() => _avatarBase64 = null);
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: semantic.expense,
                                  ),
                                  child: const Text('Hapus'),
                                ),
                              ],
                            ],
                          ),
                          if (_avatarBase64 == null) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (final colorVal in _avatarColors)
                                  GestureDetector(
                                    onTap: () {
                                      setState(
                                        () => _avatarColorValue = colorVal,
                                      );
                                    },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 160),
                                      width: 28,
                                      height: 28,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Color(colorVal),
                                        shape: BoxShape.circle,
                                        border: _avatarColorValue == colorVal
                                            ? Border.all(
                                                color:
                                                    theme.colorScheme.onSurface,
                                                width: 2.5,
                                              )
                                            : null,
                                      ),
                                      child: _avatarColorValue == colorVal
                                          ? const Icon(
                                              Icons.check_rounded,
                                              size: 15,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    _FieldLabel(label: 'Nama Lengkap'),
                    TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                        hintText: 'Masukkan nama lengkap',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _FieldLabel(label: 'Email'),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                        hintText: 'contoh@email.com',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _FieldLabel(label: 'No. Handphone'),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.phone_outlined, size: 20),
                        hintText: '08xxxxxxxxxx',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _FieldLabel(label: 'Pekerjaan / Profesi'),
                    TextField(
                      controller: _jobController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.work_outline_rounded, size: 20),
                        hintText: 'Contoh: Software Engineer, Freelancer',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _FieldLabel(label: 'Bio Singkat (Opsional)'),
                    TextField(
                      controller: _bioController,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.notes_rounded, size: 20),
                        hintText: 'Target finansial atau catatan singkat...',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm + 2,
                AppSpacing.screenHorizontal,
                AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outline),
                ),
              ),
              child: ElevatedButton(
                onPressed: _isSaving ? null : _save,
                child: Text(_isSaving ? 'Menyimpan...' : 'Simpan Perubahan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: semantic.textSecondary,
        ),
      ),
    );
  }
}
