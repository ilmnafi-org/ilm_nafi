import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/api_exception.dart';
import '../core/session.dart';
import '../services/content_service.dart';
import '../theme/app_colors.dart';
import '../widgets/async_view.dart';

/// Edit the signed-in user's display name.
///
/// Names are user-generated text, so they are checked against the moderation
/// endpoint before they are saved.
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController _name =
      TextEditingController(text: SessionController.instance.user?.name ?? '');
  late final TextEditingController _email =
      TextEditingController(text: SessionController.instance.user?.email ?? '');
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 2) {
      showSnack(context, 'Enter your full name.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      if (SessionController.instance.settings.explicitContentFilter) {
        final moderation = await const ModerationService().check(name);
        if (!moderation.allowed) {
          if (!mounted) return;
          setState(() => _saving = false);
          showSnack(context, moderation.message.isEmpty ? 'That name is not allowed.' : moderation.message);
          return;
        }
      }
      await SessionController.instance.updateProfile(name: name);
      if (!mounted) return;
      showSnack(context, 'Profile updated.');
      Navigator.pop(context);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showErrorSnack(context, error);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, 'Could not update your profile.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          backgroundColor: AppColors.cream,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.ink),
          ),
          title: const Text('Personal details',
              style: TextStyle(color: AppColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
          centerTitle: true,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
          children: [
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Full name'),
            ),
            const SizedBox(height: 14),
            TextField(
              readOnly: true,
              controller: _email,
              decoration: const InputDecoration(
                labelText: 'Email address',
                helperText: 'Email changes are not supported yet.',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Save changes'),
            ),
          ],
        ),
      );
}
