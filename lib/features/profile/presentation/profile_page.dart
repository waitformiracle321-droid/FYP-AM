import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/presentation/auth_controller.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _email;
  late final TextEditingController _role;
  String? _photoName;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).valueOrNull;
    _name = TextEditingController(text: user?.fullName ?? '');
    _username = TextEditingController(text: user?.username ?? '');
    _email = TextEditingController(text: user?.email ?? '');
    _role = TextEditingController(text: user?.role ?? 'Admin');
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _email.dispose();
    _role.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    setState(() => _photoName = file.name);
  }

  Future<void> _save() async {
    final current = ref.read(authControllerProvider).valueOrNull;
    if (current == null) return;
    await ref.read(authControllerProvider.notifier).updateProfile(
          current.copyWith(
            fullName: _name.text,
            username: _username.text,
            email: _email.text,
          ),
        );
    if (mounted) {
      AppToast.show(context, title: 'Profile updated', message: 'Your changes have been saved.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const PageHeader(
          title: 'My Profile',
          subtitle: 'Manage your personal details and photo.',
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: scheme.primary,
                    child: Text(
                      user?.initial ?? 'A',
                      style: TextStyle(
                        color: scheme.onPrimary,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ElevatedButton(
                          onPressed: _pickPhoto,
                          child: const Text('Upload New Photo'),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _photoName ?? 'JPG, GIF or PNG. Max size of 800K',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              LayoutBuilder(
                builder: (context, c) {
                  final stacked = c.maxWidth < 640;
                  final fields = [
                    AppTextField(label: 'Full Name', controller: _name, requiredField: true),
                    AppTextField(label: 'Username', controller: _username, requiredField: true),
                    AppTextField(label: 'Email Address', controller: _email, requiredField: true),
                    AppTextField(
                      label: 'System Role',
                      controller: _role,
                      readOnly: true,
                    ),
                  ];
                  if (stacked) {
                    return Column(
                      children: [
                        for (final f in fields) ...[f, const SizedBox(height: 12)],
                      ],
                    );
                  }
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: fields[0]),
                          const SizedBox(width: 12),
                          Expanded(child: fields[1]),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: fields[2]),
                          const SizedBox(width: 12),
                          Expanded(child: fields[3]),
                        ],
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: _save,
                  child: const Text('Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
