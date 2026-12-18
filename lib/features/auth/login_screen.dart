import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/auth_validators.dart';
import '../../data/repositories/auth_repository.dart';
import '../../widgets/gold_button.dart';
import '../common/providers/app_providers.dart';
import '../common/providers/language_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  bool _isLoading = false;

  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _phoneError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  bool _validate(bool isGu) {
    final nameErr = _isRegisterMode
        ? AuthValidators.validateName(_nameController.text, isGu: isGu)
        : null;
    final emailErr =
        AuthValidators.validateEmail(_emailController.text, isGu: isGu);
    final passwordErr = AuthValidators.validatePassword(
      _passwordController.text,
      isGu: isGu,
      isSignUp: _isRegisterMode,
    );
    final phoneErr = _isRegisterMode
        ? AuthValidators.validateOptionalPhone(_phoneController.text, isGu: isGu)
        : null;

    setState(() {
      _nameError = nameErr;
      _emailError = emailErr;
      _passwordError = passwordErr;
      _phoneError = phoneErr;
    });

    return nameErr == null &&
        emailErr == null &&
        passwordErr == null &&
        phoneErr == null;
  }

  Future<void> _onSubmit(bool isGu) async {
    if (!_validate(isGu)) return;

    setState(() => _isLoading = true);
    try {
      final notifier = ref.read(authStateProvider.notifier);
      if (_isRegisterMode) {
        await notifier.registerWithEmailPassword(
          fullName: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          mobileNumber: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
        );
      } else {
        await notifier.signInWithEmailPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      }
      if (mounted) {
        context.go('/home');
      }
    } on AuthFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.localizedMessage(isGu))),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isGu
                  ? 'પ્રમાણીકરણ નિષ્ફળ ગયું. કૃપા કરીને ફરી પ્રયાસ કરો.'
                  : 'Authentication failed. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _showForgotPasswordDialog(bool isGu) async {
    final resetController = TextEditingController(
      text: _emailController.text.trim(),
    );
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.creamCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            isGu ? 'પાસવર્ડ રીસેટ કરો' : 'Reset Password',
            style: AppTypography.heading(fontSize: 18),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isGu
                    ? 'પાસવર્ડ રીસેટ લિંક મેળવવા માટે તમારું ઇમેઇલ દાખલ કરો.'
                    : 'Enter your email address to receive a password reset link.',
                style: AppTypography.manrope(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: resetController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: 'name@example.com',
                  errorText: dialogError,
                  filled: true,
                  fillColor: const Color(0xFFFBF6EE),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isGu ? 'રદ કરો' : 'Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.goldStart,
                foregroundColor: AppColors.goldButtonText,
              ),
              onPressed: () async {
                final err = AuthValidators.validateEmail(
                  resetController.text,
                  isGu: isGu,
                );
                if (err != null) {
                  setDialogState(() => dialogError = err);
                  return;
                }
                try {
                  await ref
                      .read(authStateProvider.notifier)
                      .sendPasswordResetEmail(resetController.text.trim());
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                  }
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isGu
                              ? 'જો આ ઇમેઇલ રજિસ્ટર હશે, તો રીસેટ લિંક મોકલવામાં આવી છે.'
                              : 'If an account exists for this email, a reset link has been sent.',
                        ),
                      ),
                    );
                  }
                } on AuthFailure catch (e) {
                  setDialogState(() => dialogError = e.localizedMessage(isGu));
                }
              },
              child: Text(isGu ? 'લિંક મોકલો' : 'Send Link'),
            ),
          ],
        ),
      ),
    );
    resetController.dispose();
  }

  Future<void> _onGuest() async {
    setState(() => _isLoading = true);
    await ref.read(authStateProvider.notifier).continueAsGuest();
    if (mounted) {
      setState(() => _isLoading = false);
      context.go('/home');
    }
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData prefixIcon,
    String? errorText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: Icon(prefixIcon, size: 20),
      suffixIcon: suffixIcon,
      errorText: errorText,
      filled: true,
      fillColor: const Color(0xFFFBF6EE),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.creamCardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.creamCardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.goldDark, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isGu = ref.watch(languageProvider) == 'gu';

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Top language switch
              Align(
                alignment: Alignment.topRight,
                child: TextButton.icon(
                  onPressed: () {
                    ref.read(languageProvider.notifier).toggleLanguage();
                  },
                  icon: const Icon(
                    Icons.language,
                    size: 16,
                    color: AppColors.textPrimary,
                  ),
                  label: Text(
                    isGu ? 'English' : 'ગુજરાતી',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 8),

              Hero(
                tag: 'app_logo',
                child: Image.asset(
                  AppConfig.logoLoginPath,
                  width: 96,
                  height: 96,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Image.asset(
                    AppConfig.logoPath,
                    width: 96,
                    height: 96,
                    fit: BoxFit.contain,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Text(
                AppConfig.appName,
                style: AppTypography.heading(
                  fontSize: 22,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                AppConfig.tagline,
                style: AppTypography.manrope(
                  fontSize: 13,
                  color: AppColors.goldDark,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 24),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.creamCard,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.creamCardBorder,
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _isRegisterMode
                              ? (isGu ? 'નવું એકાઉન્ટ બનાવો' : 'Create Account')
                              : (isGu ? 'સ્વાગત છે' : 'Welcome Back'),
                          style: AppTypography.heading(
                            fontSize: 20,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextButton(
                          onPressed: _isLoading
                              ? null
                              : () {
                                  setState(() {
                                    _isRegisterMode = !_isRegisterMode;
                                    _nameError = null;
                                    _emailError = null;
                                    _passwordError = null;
                                    _phoneError = null;
                                  });
                                },
                          child: Text(
                            _isRegisterMode
                                ? (isGu ? 'લોગિન' : 'Sign In')
                                : (isGu ? 'નવું એકાઉન્ટ' : 'Register'),
                            style: AppTypography.manrope(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.goldDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isRegisterMode
                          ? (isGu
                              ? 'તમારું નામ અને ઇમેઇલ વડે રજીસ્ટર કરો'
                              : 'Register with your name and email')
                          : (isGu
                              ? 'ચાલુ રાખવા માટે લોગિન કરો'
                              : 'Login to continue with Murlidhar Ceramic'),
                      style: AppTypography.manrope(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 18),

                    if (_isRegisterMode) ...[
                      Text(
                        isGu ? 'પૂરું નામ *' : 'Full Name *',
                        style: AppTypography.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        decoration: _inputDecoration(
                          hintText: isGu ? 'દા.ત. રાહુલ પટેલ' : 'e.g. Rahul Patel',
                          prefixIcon: Icons.person_outline,
                          errorText: _nameError,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    Text(
                      isGu ? 'ઇમેઇલ *' : 'Email *',
                      style: AppTypography.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        hintText: 'name@example.com',
                        prefixIcon: Icons.email_outlined,
                        errorText: _emailError,
                      ),
                    ),

                    const SizedBox(height: 14),

                    Text(
                      isGu ? 'પાસવર્ડ *' : 'Password *',
                      style: AppTypography.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: _isRegisterMode
                          ? TextInputAction.next
                          : TextInputAction.done,
                      decoration: _inputDecoration(
                        hintText: _isRegisterMode
                            ? (isGu ? 'ઓછામાં ઓછા 8 અક્ષર' : 'Minimum 8 characters')
                            : '••••••••',
                        prefixIcon: Icons.lock_outline,
                        errorText: _passwordError,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                    ),

                    if (_isRegisterMode) ...[
                      const SizedBox(height: 14),
                      Text(
                        isGu ? 'મોબાઇલ નંબર (વૈકલ્પિક)' : 'Mobile Number (Optional)',
                        style: AppTypography.manrope(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        decoration: _inputDecoration(
                          hintText: '98765 43210',
                          prefixIcon: Icons.phone_outlined,
                          errorText: _phoneError,
                        ).copyWith(counterText: ''),
                      ),
                    ] else ...[
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _isLoading
                              ? null
                              : () => _showForgotPasswordDialog(isGu),
                          child: Text(
                            isGu ? 'પાસવર્ડ ભૂલી ગયા?' : 'Forgot Password?',
                            style: AppTypography.manrope(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.goldDark,
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    GoldButton(
                      text: _isRegisterMode
                          ? (isGu ? 'એકાઉન્ટ બનાવો' : 'Create Account')
                          : (isGu ? 'લોગિન કરો' : 'Sign In'),
                      onPressed: _isLoading ? null : () => _onSubmit(isGu),
                      isLoading: _isLoading,
                      variant: GoldButtonVariant.black,
                      icon: Icons.arrow_forward_rounded,
                      width: double.infinity,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  const Expanded(
                    child: Divider(color: AppColors.creamCardBorder),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      isGu ? 'અથવા અન્ય વિકલ્પ' : 'or continue with',
                      style: AppTypography.manrope(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Divider(color: AppColors.creamCardBorder),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              OutlinedButton(
                onPressed: _isLoading ? null : _onGuest,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(
                    color: AppColors.creamCardBorder,
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      size: 20,
                      color: AppColors.textPrimary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isGu ? 'મહેમાન તરીકે આગળ વધો' : 'Continue as Guest',
                      style: AppTypography.manrope(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              TextButton(
                onPressed: () => context.push('/admin/login'),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.admin_panel_settings_outlined,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isGu ? 'એડમિન પોર્ટલ →' : 'Admin Portal →',
                      style: AppTypography.manrope(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
