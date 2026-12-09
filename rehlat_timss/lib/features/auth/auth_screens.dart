import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../../config.dart';
import '../../core/errors.dart';
import '../../core/scope.dart';
import '../../core/theme.dart';
import '../../core/validators.dart';
import '../../widgets/common.dart';
import '../../widgets/mascot.dart';

void _backToRoot(BuildContext context) =>
    Navigator.of(context).popUntil((r) => r.isFirst);

bool _isUnconfirmed(Object e) {
  if (e is AuthException) {
    final code = e.code ?? '';
    return code == 'email_not_confirmed' ||
        e.message.toLowerCase().contains('email not confirmed');
  }
  return false;
}

/// الشاشة الأولى: ترحيب وخياران.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SpaceBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Mascot(size: 130, mood: MascotMood.cheer),
                    const SizedBox(height: 10),
                    Text(
                      appName,
                      style: tx(
                        44,
                        weight: 900,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'تدرب على أسئلة الرياضيات والعلوم على طريقة اختبار تيمز، واجمع النقاط، واكتشف المختبر ثلاثي الأبعاد!',
                      textAlign: TextAlign.center,
                      style: tx(18, color: const Color(0xFFDCD6FF)),
                    ),
                    const SizedBox(height: 34),
                    BigButton(
                      label: 'حساب جديد',
                      icon: Icons.rocket_launch_rounded,
                      color: AppColors.yellow,
                      darkColor: AppColors.yellowDark,
                      textColor: AppColors.ink,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const SignUpScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    BigButton(
                      label: 'لدي حساب',
                      icon: Icons.login_rounded,
                      color: Colors.white,
                      darkColor: const Color(0xFFBDB5F2),
                      textColor: AppColors.primaryDark,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const LoginScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    TextButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const LoginScreen(teacher: true),
                        ),
                      ),
                      icon: const Icon(
                        Icons.school_rounded,
                        color: Color(0xFFDCD6FF),
                      ),
                      label: Text(
                        'دخول المعلم',
                        style: tx(
                          17,
                          weight: 700,
                          color: const Color(0xFFDCD6FF),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// حقل نص موحد الشكل.
class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    this.validator,
    this.keyboard,
    this.obscure = false,
    this.suffix,
    this.icon,
    this.formatters,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.autofillHints,
    this.ltr = false,
  });

  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final TextInputType? keyboard;
  final bool obscure;
  final Widget? suffix;
  final IconData? icon;
  final List<TextInputFormatter>? formatters;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboard,
      obscureText: obscure,
      inputFormatters: formatters,
      textInputAction: textInputAction,
      onFieldSubmitted: onSubmitted,
      autofillHints: autofillHints,
      textDirection: ltr ? TextDirection.ltr : null,
      textAlign: ltr ? TextAlign.left : TextAlign.start,
      style: tx(18),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon == null ? null : Icon(icon, color: AppColors.muted),
        suffixIcon: suffix,
      ),
    );
  }
}

class _AuthPage extends StatelessWidget {
  const _AuthPage({required this.title, required this.children, this.subtitle});

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: PageShell(
        maxWidth: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Text(subtitle!, style: tx(17, color: AppColors.muted)),
                ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _school = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  int? _grade;
  bool _showPass = false;
  bool _busy = false;
  String? _gradeError;

  @override
  void dispose() {
    _name.dispose();
    _school.dispose();
    _email.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _form.currentState!.validate();
    setState(() => _gradeError = _grade == null ? 'اختر صفك.' : null);
    if (!valid || _grade == null) return;
    setState(() => _busy = true);
    final email = _email.text.trim().toLowerCase();
    try {
      await AppScope.read(context).repo.api.signUp(
        email: email,
        password: _pass.text,
        fullName: normalizeName(_name.text),
        grade: _grade!,
        school: _school.text.trim(),
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(builder: (_) => VerifyScreen(email: email)),
      );
    } catch (e) {
      if (mounted) showMessage(context, arabicError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthPage(
      title: 'حساب جديد',
      subtitle: 'املأ بياناتك الصحيحة. سنرسل كودا إلى إيميلك لتأكيد الحساب.',
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              _Field(
                controller: _name,
                label: 'الاسم الثلاثي',
                icon: Icons.person_rounded,
                validator: validateFullName,
                autofillHints: const [AutofillHints.name],
              ),
              const SizedBox(height: 14),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  'الصف',
                  style: tx(16, weight: 700, color: AppColors.muted),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _GradeChoice(
                      grade: 4,
                      selected: _grade == 4,
                      onTap: () => setState(() => _grade = 4),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _GradeChoice(
                      grade: 8,
                      selected: _grade == 8,
                      onTap: () => setState(() => _grade = 8),
                    ),
                  ),
                ],
              ),
              if (_gradeError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      _gradeError!,
                      style: tx(14, color: AppColors.red),
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              _Field(
                controller: _school,
                label: 'اسم المدرسة',
                icon: Icons.school_rounded,
                validator: validateSchool,
              ),
              const SizedBox(height: 14),
              _Field(
                controller: _email,
                label: 'الإيميل',
                icon: Icons.email_rounded,
                keyboard: TextInputType.emailAddress,
                validator: validateEmail,
                ltr: true,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 14),
              _Field(
                controller: _pass,
                label: 'كلمة السر',
                icon: Icons.lock_rounded,
                obscure: !_showPass,
                validator: validatePassword,
                ltr: true,
                suffix: IconButton(
                  tooltip: _showPass ? 'إخفاء' : 'إظهار',
                  icon: Icon(
                    _showPass
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                  ),
                  onPressed: () => setState(() => _showPass = !_showPass),
                ),
              ),
              const SizedBox(height: 14),
              _Field(
                controller: _pass2,
                label: 'أعد كتابة كلمة السر',
                icon: Icons.lock_outline_rounded,
                obscure: !_showPass,
                ltr: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                validator: (v) =>
                    v != _pass.text ? 'كلمتا السر غير متطابقتين.' : null,
              ),
              const SizedBox(height: 24),
              BigButton(
                label: 'إنشاء الحساب',
                icon: Icons.rocket_launch_rounded,
                loading: _busy,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GradeChoice extends StatelessWidget {
  const _GradeChoice({
    required this.grade,
    required this.selected,
    required this.onTap,
  });

  final int grade;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = grade == 4 ? 'الصف الرابع' : 'الصف الثامن';
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.primaryDark : AppColors.line,
              width: 2.5,
            ),
          ),
          child: Column(
            children: [
              Text(
                '$grade',
                style: tx(
                  34,
                  weight: 900,
                  color: selected ? Colors.white : AppColors.primary,
                  height: 1.1,
                ),
              ),
              Text(
                name,
                style: tx(
                  16,
                  weight: 700,
                  color: selected ? Colors.white : AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// إدخال كود تأكيد الإيميل.
class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key, required this.email});

  final String email;

  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  bool _busy = false;
  int _cooldown = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_cooldown <= 1) {
        t.cancel();
      }
      if (mounted)
        setState(() => _cooldown = _cooldown > 0 ? _cooldown - 1 : 0);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final app = AppScope.read(context);
    try {
      await app.repo.api.confirmSignup(widget.email, _code.text.trim());
      await app.refresh();
      if (mounted) _backToRoot(context);
    } catch (e) {
      if (mounted) showMessage(context, arabicError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    try {
      await AppScope.read(context).repo.api.resendSignup(widget.email);
      if (!mounted) return;
      _startCooldown();
      showMessage(context, 'أرسلنا كودا جديدا إلى إيميلك.');
    } catch (e) {
      if (mounted) showMessage(context, arabicError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthPage(
      title: 'تأكيد الإيميل',
      subtitle:
          'أرسلنا كودا مكونا من أرقام إلى ${widget.email}. اكتبه هنا. قد تجده في صندوق الرسائل غير المرغوبة (Spam).',
      children: [
        Form(
          key: _form,
          child: _Field(
            controller: _code,
            label: 'الكود',
            icon: Icons.pin_rounded,
            keyboard: TextInputType.number,
            ltr: true,
            formatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(8),
            ],
            validator: validateCode,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _confirm(),
            autofillHints: const [AutofillHints.oneTimeCode],
          ),
        ),
        const SizedBox(height: 22),
        BigButton(
          label: 'تأكيد',
          icon: Icons.verified_rounded,
          loading: _busy,
          onPressed: _confirm,
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: _cooldown == 0 ? _resend : null,
          child: Text(
            _cooldown == 0
                ? 'لم يصلني الكود، أرسل كودا جديدا'
                : 'إعادة الإرسال بعد $_cooldown ثانية',
            style: tx(16, weight: 700),
          ),
        ),
      ],
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.teacher = false});

  final bool teacher;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  bool _show = false;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final app = AppScope.read(context);
    final email = _email.text.trim().toLowerCase();
    try {
      await app.login(email, _pass.text, teacher: widget.teacher);
      if (mounted) _backToRoot(context);
    } catch (e) {
      if (!mounted) return;
      if (_isUnconfirmed(e)) {
        try {
          await app.repo.api.resendSignup(email);
        } catch (_) {
          // الكود السابق ما زال صالحا إذا فشل الإرسال.
        }
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => VerifyScreen(email: email)),
        );
      } else {
        showMessage(context, arabicError(e), error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthPage(
      title: widget.teacher ? 'دخول المعلم' : 'تسجيل الدخول',
      subtitle: widget.teacher ? 'هذه البوابة لحساب المعلم فقط.' : null,
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              _Field(
                controller: _email,
                label: 'الإيميل',
                icon: Icons.email_rounded,
                keyboard: TextInputType.emailAddress,
                validator: validateEmail,
                ltr: true,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 14),
              _Field(
                controller: _pass,
                label: 'كلمة السر',
                icon: Icons.lock_rounded,
                obscure: !_show,
                ltr: true,
                validator: (v) => (v ?? '').isEmpty ? 'اكتب كلمة السر.' : null,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                autofillHints: const [AutofillHints.password],
                suffix: IconButton(
                  tooltip: _show ? 'إخفاء' : 'إظهار',
                  icon: Icon(
                    _show
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                  ),
                  onPressed: () => setState(() => _show = !_show),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        BigButton(
          label: 'دخول',
          icon: Icons.login_rounded,
          loading: _busy,
          onPressed: _submit,
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => const ForgotPasswordScreen(),
            ),
          ),
          child: Text('نسيت كلمة السر؟', style: tx(16, weight: 700)),
        ),
        if (!widget.teacher)
          TextButton(
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute<void>(builder: (_) => const SignUpScreen()),
            ),
            child: Text(
              'ليس لدي حساب، أريد إنشاء حساب',
              style: tx(16, weight: 700, color: AppColors.muted),
            ),
          ),
      ],
    );
  }
}

/// استعادة كلمة السر بكود يصل إلى الإيميل.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _pass = TextEditingController();
  bool _sent = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (validateEmail(_email.text) != null) {
      showMessage(context, validateEmail(_email.text)!, error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await AppScope.read(
        context,
      ).repo.api.sendRecovery(_email.text.trim().toLowerCase());
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) showMessage(context, arabicError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await AppScope.read(context).repo.api.resetPassword(
        _email.text.trim().toLowerCase(),
        _code.text.trim(),
        _pass.text,
      );
      if (!mounted) return;
      showMessage(context, 'تم تغيير كلمة السر. سجل دخولك بها الآن.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, arabicError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthPage(
      title: 'استعادة كلمة السر',
      subtitle: _sent
          ? 'أرسلنا كودا إلى إيميلك. اكتبه مع كلمة السر الجديدة.'
          : 'اكتب إيميلك وسنرسل لك كودا لتغيير كلمة السر.',
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              _Field(
                controller: _email,
                label: 'الإيميل',
                icon: Icons.email_rounded,
                keyboard: TextInputType.emailAddress,
                ltr: true,
                validator: validateEmail,
              ),
              if (_sent) ...[
                const SizedBox(height: 14),
                _Field(
                  controller: _code,
                  label: 'الكود',
                  icon: Icons.pin_rounded,
                  keyboard: TextInputType.number,
                  ltr: true,
                  formatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(8),
                  ],
                  validator: validateCode,
                ),
                const SizedBox(height: 14),
                _Field(
                  controller: _pass,
                  label: 'كلمة السر الجديدة',
                  icon: Icons.lock_rounded,
                  obscure: true,
                  ltr: true,
                  validator: validatePassword,
                  textInputAction: TextInputAction.done,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        BigButton(
          label: _sent ? 'تغيير كلمة السر' : 'إرسال الكود',
          icon: _sent ? Icons.check_circle_rounded : Icons.send_rounded,
          loading: _busy,
          onPressed: _sent ? _reset : _send,
        ),
      ],
    );
  }
}
