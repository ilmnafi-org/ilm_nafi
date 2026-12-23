import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/auth_header.dart';
import '../widgets/brand_logo.dart';
import '../widgets/primary_button.dart';
import 'app_shell.dart';

enum AuthMode { signIn, register, forgotPassword }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  AuthMode _mode = AuthMode.signIn;
  bool _obscurePassword = true;
  bool _acceptedTerms = false;
  bool _loading = false;

  @override
  void dispose() {
    for (final controller in [_name, _email, _password, _confirmPassword]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isRegister = _mode == AuthMode.register;
    final isForgot = _mode == AuthMode.forgotPassword;
    final title = isForgot ? 'Reset your password' : isRegister ? 'Begin your journey' : 'Welcome back';
    final subtitle = isForgot
        ? "Enter your email and we'll send a secure reset link."
        : isRegister
            ? 'A calmer way to build a life of learning and remembrance.'
            : 'Open Ilm Nafi and return to what matters today.';

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth > 760;
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom + 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: wide
                    ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        const Expanded(child: _AuthWelcomePanel()),
                        Expanded(child: _AuthForm(title: title, subtitle: subtitle, isRegister: isRegister, isForgot: isForgot, owner: this)),
                      ])
                    : _AuthForm(title: title, subtitle: subtitle, isRegister: isRegister, isForgot: isForgot, owner: this),
              ),
            );
          },
        ),
      ),
    );
  }

  void _changeMode(AuthMode mode) => setState(() {
        _mode = mode;
        _formKey.currentState?.reset();
      });

  void _submit() {
    if (!_formKey.currentState!.validate() || (_mode == AuthMode.register && !_acceptedTerms)) {
      setState(() {});
      return;
    }
    if (_mode == AuthMode.forgotPassword) {
      showDialog<void>(context: context, builder: (context) => const _ResetSentDialog());
      return;
    }
    setState(() => _loading = true);
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _loading = false);
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AppShell()));
    });
  }

  void _openPreview() => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AppShell()));

  String? _emailValidator(String? value) {
    final email = (value ?? '').trim();
    if (email.isEmpty) return 'Enter your email address';
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email) ? null : 'Enter a valid email address';
  }
}

class _AuthForm extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isRegister;
  final bool isForgot;
  final _AuthScreenState owner;

  const _AuthForm({required this.title, required this.subtitle, required this.isRegister, required this.isForgot, required this.owner});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: owner._formKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                AuthHeader(title: title, subtitle: subtitle, centered: true),
                const SizedBox(height: 28),
                if (isRegister) ...[
                  _field(owner._name, 'Full name', autofill: AutofillHints.name, validator: (value) => (value ?? '').trim().isEmpty ? 'Enter your name' : null),
                  const SizedBox(height: 14),
                ],
                _field(owner._email, 'Email address', type: TextInputType.emailAddress, autofill: AutofillHints.email, validator: owner._emailValidator),
                if (!isForgot) ...[
                  const SizedBox(height: 14),
                  _passwordField(owner._password, 'Password', isRegister ? AutofillHints.newPassword : AutofillHints.password, owner),
                  if (isRegister) ...[
                    _strengthIndicator(owner._password),
                    const SizedBox(height: 14),
                    _passwordField(owner._confirmPassword, 'Confirm password', AutofillHints.newPassword, owner, validator: (value) => value != owner._password.text ? 'Passwords do not match' : null),
                  ],
                ],
                if (isRegister) CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: owner._acceptedTerms,
                      onChanged: (value) => owner.setState(() => owner._acceptedTerms = value ?? false),
                      title: const Text('I agree to the Terms and Privacy Policy', style: TextStyle(fontSize: 13, color: AppColors.muted)),
                    ),
                if (!isRegister && !isForgot) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => owner._changeMode(AuthMode.forgotPassword), child: const Text('Forgot password?'))),
                const SizedBox(height: 9),
                PrimaryButton(label: isForgot ? 'Send reset link' : isRegister ? 'Create account' : 'Sign in', loading: owner._loading, onPressed: owner._submit),
                const SizedBox(height: 15),
                Center(child: TextButton(onPressed: () => owner._changeMode(isForgot ? AuthMode.signIn : isRegister ? AuthMode.signIn : AuthMode.register), child: Text(isForgot ? 'Back to sign in' : isRegister ? 'Already have an account? Sign in' : 'New to Ilm Nafi? Create an account'))),
                if (!isForgot) const Padding(padding: EdgeInsets.only(top: 19), child: Row(children: [Expanded(child: Divider(color: AppColors.line)), Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('or continue with', style: TextStyle(color: AppColors.muted, fontSize: 12))), Expanded(child: Divider(color: AppColors.line))])),
                if (!isForgot) ...[
                  const SizedBox(height: 13),
                  OutlinedButton.icon(onPressed: () {}, icon: const Icon(CupertinoIcons.mail, size: 19), label: const Text('Continue with email link'), style: OutlinedButton.styleFrom(foregroundColor: AppColors.ink, side: const BorderSide(color: AppColors.line), minimumSize: const Size.fromHeight(50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)))),
                ],
                const SizedBox(height: 9),
                TextButton.icon(
                  onPressed: owner._openPreview,
                  icon: const Icon(CupertinoIcons.eye, size: 17),
                  label: const Text('Preview the app without an account'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.forest),
                ),
              ]),
            ),
          ),
        ),
      );

  static TextFormField _field(TextEditingController controller, String label, {TextInputType? type, String? autofill, String? Function(String?)? validator}) => TextFormField(controller: controller, keyboardType: type, autofillHints: autofill == null ? null : [autofill], scrollPadding: const EdgeInsets.only(bottom: 160), validator: validator, decoration: InputDecoration(labelText: label));

  static TextFormField _passwordField(TextEditingController controller, String label, String autofill, _AuthScreenState owner, {String? Function(String?)? validator}) => TextFormField(controller: controller, obscureText: owner._obscurePassword, autofillHints: [autofill], scrollPadding: const EdgeInsets.only(bottom: 160), validator: validator ?? (value) => (value ?? '').isEmpty ? 'Enter your password' : null, onChanged: (_) => owner.setState(() {}), decoration: InputDecoration(labelText: label, suffixIcon: IconButton(tooltip: owner._obscurePassword ? 'Show password' : 'Hide password', onPressed: () => owner.setState(() => owner._obscurePassword = !owner._obscurePassword), icon: Icon(owner._obscurePassword ? CupertinoIcons.eye : CupertinoIcons.eye_slash))));

  static Widget _strengthIndicator(TextEditingController controller) {
    final length = controller.text.length;
    final label = length < 8 ? 'Use at least 8 characters' : length < 12 ? 'Medium' : 'Strong';
    return Padding(padding: const EdgeInsets.only(top: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Password strength: $label', style: const TextStyle(fontSize: 12, color: AppColors.muted)), const SizedBox(height: 5), ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: length < 8 ? .25 : length < 12 ? .6 : 1, minHeight: 5, color: length < 8 ? AppColors.coral : AppColors.forest, backgroundColor: AppColors.mist))]));
  }
}

class _AuthWelcomePanel extends StatelessWidget {
  const _AuthWelcomePanel();

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.fromLTRB(42, 42, 42, 42),
        decoration: BoxDecoration(color: AppColors.deepForest, borderRadius: BorderRadius.circular(32)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            BrandMark(size: 48, light: true),
            const SizedBox(width: 12),
            const Text('Ilm Nafi', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.5)),
          ]),
          Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
            const Text('A little more\nmeaning, every day.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 42, height: 1.06, fontWeight: FontWeight.w800, letterSpacing: -1.4)),
            const SizedBox(height: 19),
            const Text("Keep Qur'an close. Practice with presence. Learn at a pace that lasts.", textAlign: TextAlign.center, style: TextStyle(color: AppColors.mint, fontSize: 16, height: 1.45)),
            const SizedBox(height: 30),
            Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: const [_FeaturePill(icon: CupertinoIcons.waveform, label: "Ghost Muraja'ah"), _FeaturePill(icon: CupertinoIcons.check_mark_circled, label: 'Salah accountability')]),
          ]),
          const Text('"The most beloved deeds to Allah are those that are consistent, even if small."', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 13, height: 1.4, fontStyle: FontStyle.italic)),
        ]),
      );
}

class _FeaturePill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FeaturePill({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), decoration: BoxDecoration(color: Colors.white.withOpacity(.1), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withOpacity(.12))), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: AppColors.gold, size: 17), const SizedBox(width: 7), Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12))]));
}

class _ResetSentDialog extends StatelessWidget {
  const _ResetSentDialog();
  @override
  Widget build(BuildContext context) => AlertDialog(icon: const Icon(CupertinoIcons.mail, color: AppColors.forest, size: 32), title: const Text('Check your inbox'), content: const Text('If an account exists for that email, a secure reset link is on its way.'), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done'))]);
}
