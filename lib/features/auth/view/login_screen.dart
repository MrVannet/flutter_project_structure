import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_color.dart';
import '../../../core/theme/app_font_size.dart';
import '../../../core/utils/app_language.dart';
import '../../../core/utils/extensions/context_extension.dart';
import '../../../core/utils/validators/form_validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_input_text.dart';
import '../../../core/widgets/app_label.dart';
import '../viewmodel/auth_view_model_bloc.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocusNode = FocusNode();

  late final AnimationController _entranceController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  bool _obscurePassword = true;
  bool _submitted = false;
  bool _changingLanguage = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    final curve = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    _fadeAnimation = curve;
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(curve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entranceController.value = 1;
    } else if (_entranceController.status == AnimationStatus.dismissed) {
      _entranceController.forward();
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  void _submit() {
    context.hideKeyboard();
    if (!_submitted) {
      setState(() => _submitted = true);
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthViewModelBloc>().add(
      AuthLoginSubmitted(
        username: _usernameController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  Future<void> _changeLanguage(String code) async {
    if (_changingLanguage) return;
    if (Localizations.localeOf(context).languageCode == code) return;
    setState(() => _changingLanguage = true);
    try {
      await AppLanguage.setLanguage(code);
    } catch (_) {
      if (mounted) {
        context.showSnackBar(context.tr('language_change_failed'));
      }
    } finally {
      if (mounted) {
        setState(() => _changingLanguage = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLang = Localizations.localeOf(context).languageCode;
    return Scaffold(
      backgroundColor: AppColors.surfaceSubtle,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _LoginBackground(),
          GestureDetector(
            onTap: context.hideKeyboard,
            behavior: HitTestBehavior.translucent,
            child: SafeArea(
              child: BlocConsumer<AuthViewModelBloc, AuthViewModelState>(
                listener: (context, state) {
                  switch (state) {
                    case AuthViewModelSuccess():
                      TextInput.finishAutofillContext();
                      // The tokens are saved: the router's redirect opens the
                      // app, so do not navigate here.
                      context.showSnackBar(context.tr('login_success'));
                    // A failure is shown in the form.
                    case AuthViewModelInitial() ||
                        AuthViewModelLoading() ||
                        AuthViewModelFailure():
                      break;
                  }
                },
                builder: (context, state) {
                  final isLoading = state is AuthViewModelLoading;
                  final errorMessage = switch (state) {
                    AuthViewModelFailure(:final error) => error.description,
                    _ => null,
                  };
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 600;
                      final horizontalPadding = isWide ? 32.0 : 20.0;
                      const verticalPadding = 16.0;
                      final minHeight =
                          (constraints.maxHeight - verticalPadding * 2)
                              .clamp(0.0, double.infinity)
                              .toDouble();
                      return SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                          vertical: verticalPadding,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: minHeight),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Align(
                                alignment: Alignment.centerRight,
                                child: _LanguageSwitcher(
                                  currentCode: currentLang,
                                  disabled: _changingLanguage || isLoading,
                                  onChanged: _changeLanguage,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 420,
                                    ),
                                    child: FadeTransition(
                                      opacity: _fadeAnimation,
                                      child: SlideTransition(
                                        position: _slideAnimation,
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            const _LoginHeader(),
                                            const SizedBox(height: 20),
                                            _LoginFormCard(
                                              isWide: isWide,
                                              formKey: _formKey,
                                              autovalidate: _submitted,
                                              usernameController:
                                                  _usernameController,
                                              passwordController:
                                                  _passwordController,
                                              passwordFocusNode:
                                                  _passwordFocusNode,
                                              obscurePassword: _obscurePassword,
                                              isLoading: isLoading,
                                              errorMessage: errorMessage,
                                              onTogglePassword: () => setState(
                                                () => _obscurePassword =
                                                    !_obscurePassword,
                                              ),
                                              onSubmit: _submit,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft ambient gradient accents behind the login surface.
class _LoginBackground extends StatelessWidget {
  const _LoginBackground();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: -120,
              right: -90,
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primary.withValues(alpha: 0.14),
                      AppColors.primary.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -140,
              left: -100,
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primary.withValues(alpha: 0.08),
                      AppColors.primary.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact pill toggle to switch between English and Khmer on the login screen.
class _LanguageSwitcher extends StatelessWidget {
  const _LanguageSwitcher({
    required this.currentCode,
    required this.disabled,
    required this.onChanged,
  });

  final String currentCode;
  final bool disabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // The visible pill is lower than the area that can be tapped.
        Positioned.fill(
          top: _LanguageOption.tapPadding - 3,
          bottom: _LanguageOption.tapPadding - 3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _LanguageOption(
                label: 'EN',
                semanticLabel: 'English',
                selected: currentCode == 'en',
                disabled: disabled,
                onTap: () => onChanged('en'),
              ),
              _LanguageOption(
                label: 'ខ្មែរ',
                semanticLabel: 'ភាសាខ្មែរ',
                selected: currentCode == 'km',
                disabled: disabled,
                onTap: () => onChanged('km'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  /// Space above and below the option that can be tapped too, for a touch
  /// target at least 48 high.
  static const double tapPadding = 10;

  final String label;
  final String semanticLabel;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: disabled ? null : onTap,
          borderRadius: BorderRadius.circular(999),
          // The ripple would show the larger tap area around the pill.
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: tapPadding),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              constraints: const BoxConstraints(minWidth: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppFontSizes.caption,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? AppColors.white : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginHeader extends StatelessWidget {
  const _LoginHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primary, AppColors.primaryDark],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.28),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.lock_person_rounded,
            size: 28,
            color: AppColors.white,
          ),
        ),
        const SizedBox(height: 16),
        AppLabel(
          text: context.tr('login'),
          fontSize: AppFontSizes.headline,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          letterSpacing: -0.5,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        AppLabel(
          text: context.tr('login_subtitle'),
          fontSize: AppFontSizes.small,
          color: AppColors.textSecondary,
          lineHeight: 1.45,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _LoginFormCard extends StatelessWidget {
  const _LoginFormCard({
    required this.isWide,
    required this.formKey,
    required this.autovalidate,
    required this.usernameController,
    required this.passwordController,
    required this.passwordFocusNode,
    required this.obscurePassword,
    required this.isLoading,
    required this.errorMessage,
    required this.onTogglePassword,
    required this.onSubmit,
  });

  final bool isWide;
  final GlobalKey<FormState> formKey;
  final bool autovalidate;
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final FocusNode passwordFocusNode;
  final bool obscurePassword;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onTogglePassword;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final hintStyle = const TextStyle(
      color: AppColors.textSecondary,
      fontSize: AppFontSizes.small,
    );
    final inputStyle = const TextStyle(
      color: AppColors.textPrimary,
      fontSize: AppFontSizes.body,
    );

    return Container(
      padding: EdgeInsets.all(isWide ? 28 : 22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Form(
        key: formKey,
        autovalidateMode: autovalidate
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        // AutofillGroup lets password managers fill and save both fields.
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ErrorBanner(message: errorMessage),
              _FieldLabel(text: context.tr('username')),
              const SizedBox(height: 6),
              AppInputText(
                controller: usernameController,
                enabled: !isLoading,
                hintText: context.tr('username_hint'),
                hintStyle: hintStyle,
                textStyle: inputStyle,
                fillColor: AppColors.surfaceSubtle,
                borderColor: AppColors.border,
                borderRadius: 14,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 16,
                ),
                prefixIcon: const Icon(
                  Icons.person_outline_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
                onFieldSubmitted: (_) => passwordFocusNode.requestFocus(),
                validator: FormValidators.loginUsername,
              ),
              const SizedBox(height: 14),
              _FieldLabel(text: context.tr('password')),
              const SizedBox(height: 6),
              AppInputText(
                controller: passwordController,
                focusNode: passwordFocusNode,
                enabled: !isLoading,
                hintText: context.tr('password_hint'),
                hintStyle: hintStyle,
                textStyle: inputStyle,
                fillColor: AppColors.surfaceSubtle,
                borderColor: AppColors.border,
                borderRadius: 14,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 16,
                ),
                prefixIcon: const Icon(
                  Icons.lock_outline_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                suffixIcon: IconButton(
                  tooltip: context.tr(
                    obscurePassword ? 'show_password' : 'hide_password',
                  ),
                  icon: Icon(
                    obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: isLoading ? null : onTogglePassword,
                ),
                autofillHints: const [AutofillHints.password],
                obscureText: obscurePassword,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: isLoading ? null : (_) => onSubmit(),
                validator: FormValidators.loginPassword,
              ),
              const SizedBox(height: 20),
              AppButton(
                text: context.tr('login'),
                height: 52,
                borderRadius: 14,
                fontSize: AppFontSizes.body,
                fontWeight: FontWeight.w600,
                isLoading: isLoading,
                onPressed: onSubmit,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return AppLabel(
      text: text,
      fontSize: AppFontSizes.small,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final text = message;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: text == null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.errorSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.errorBorder),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: AppColors.error,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppLabel(
                          text: text,
                          fontSize: AppFontSizes.small,
                          color: AppColors.error,
                          lineHeight: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
