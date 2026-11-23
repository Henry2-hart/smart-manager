import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../dashboard/dashboard_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, this.startupError});

  final String? startupError;

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      return AuthScreen(startupError: startupError);
    }

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AuthScreen(
            startupError:
                'Unable to check your sign-in status. Please try again.',
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.data == null
            ? const AuthScreen()
            : const DashboardScreen();
      },
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.startupError});

  final String? startupError;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();
  bool signup = false;
  bool busy = false;
  bool showPassword = false;
  bool showConfirmPassword = false;
  bool showBrandPanel = true;
  bool showAuthContent = false;
  Timer? brandPanelTimer;
  Timer? authContentTimer;
  String? error;

  @override
  void dispose() {
    brandPanelTimer?.cancel();
    authContentTimer?.cancel();
    name.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });

    try {
      if (Firebase.apps.isEmpty) {
        throw FirebaseAuthException(
          code: 'firebase-not-configured',
          message: 'Firebase is not connected for this platform yet.',
        );
      }

      final auth = FirebaseAuth.instance;
      if (signup) {
        final credential = await auth.createUserWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );
        await credential.user?.updateDisplayName(name.text.trim());
      } else {
        await auth.signInWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } on FirebaseAuthException catch (exception) {
      if (mounted) {
        setState(() => error = _friendlyAuthError(exception));
      }
    } on FirebaseException {
      if (mounted) {
        setState(() => error = context.tr('authFailed'));
      }
    } catch (_) {
      if (mounted) setState(() => error = context.tr('authFailed'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> resetPassword() async {
    final emailError = _validateEmail(email.text);
    if (emailError != null) {
      setState(
        () => error = 'Enter your email address above to reset your password.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (Firebase.apps.isEmpty) {
        throw FirebaseAuthException(
          code: 'firebase-not-configured',
          message: 'Firebase is not connected for this platform yet.',
        );
      }
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr('resetEmailSent'))));
    } on FirebaseAuthException catch (exception) {
      if (mounted) {
        setState(() => error = _friendlyAuthError(exception));
      }
    } on FirebaseException {
      if (mounted) {
        setState(() => error = context.tr('authFailed'));
      }
    } catch (_) {
      if (mounted) setState(() => error = context.tr('authFailed'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> continueAsGuest() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      var cloudSession = false;
      if (Firebase.apps.isNotEmpty) {
        try {
          await FirebaseAuth.instance.signInAnonymously();
          cloudSession = true;
        } catch (_) {
          // Local guest mode remains available when anonymous sign-in or
          // network access is unavailable.
        }
      }
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
        );
        if (!cloudSession) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr('guestLocalNotice'))),
          );
        }
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String? _validateEmail(String? value) {
    final candidate = value?.trim() ?? '';
    if (candidate.isEmpty) return context.tr('enterEmail');
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(candidate)) {
      return context.tr('validEmail');
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return context.tr('enterPassword');
    if (value.length < 6) return context.tr('passwordLength');
    return null;
  }

  String _friendlyAuthError(FirebaseAuthException exception) {
    switch (exception.code) {
      case 'email-already-in-use':
        return context.tr('emailInUse');
      case 'invalid-email':
        return context.tr('validEmail');
      case 'weak-password':
        return context.tr('weakPassword');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return context.tr('incorrectCredentials');
      case 'user-disabled':
        return context.tr('accountDisabled');
      case 'too-many-requests':
        return context.tr('tooManyAttempts');
      case 'operation-not-allowed':
        return context.tr('enableEmailAuth');
      case 'firebase-not-configured':
        return context.tr('firebaseUnavailable');
      case 'network-request-failed':
        return context.tr('checkConnection');
      default:
        return context.tr('authFailed');
    }
  }

  void _switchMode() {
    setState(() {
      signup = !signup;
      error = null;
      formKey.currentState?.reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    if (brandPanelTimer == null && showBrandPanel) {
      brandPanelTimer = Timer(const Duration(milliseconds: 1800), () {
        if (!mounted) return;
        setState(() => showBrandPanel = false);
        authContentTimer = Timer(const Duration(milliseconds: 700), () {
          if (mounted) setState(() => showAuthContent = true);
        });
      });
    }
    return Scaffold(
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeInOutCubic,
                    width: showBrandPanel
                        ? (MediaQuery.sizeOf(context).width - 32) * 0.54
                        : 0,
                    child: ClipRect(
                      child: AnimatedSlide(
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeInOutCubic,
                        offset: showBrandPanel
                            ? Offset.zero
                            : const Offset(-1.1, 0),
                        child: const SizedBox.expand(child: _BrandPanel()),
                      ),
                    ),
                  ),
                  Expanded(child: _authContent(wide)),
                ],
              )
            : Stack(
                children: [
                  Positioned.fill(child: _authContent(wide)),
                  Positioned.fill(
                    child: ClipRect(
                      child: AnimatedSlide(
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeInOutCubic,
                        offset: showBrandPanel
                            ? Offset.zero
                            : const Offset(-1.1, 0),
                        child: const _BrandPanel(),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _authContent(bool wide) {
    return AnimatedOpacity(
      opacity: showAuthContent ? 1 : 0,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      child: IgnorePointer(
        ignoring: !showAuthContent,
        child: AnimatedSlide(
          offset: showAuthContent ? Offset.zero : const Offset(0.035, 0),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 56 : 26,
                vertical: 32,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!wide) ...[
                      Center(child: const _BrandMark()),
                      const SizedBox(height: 28),
                    ],
                    Text(
                      signup
                          ? context.tr('createAccount')
                          : context.tr('welcomeBack'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      signup
                          ? context.tr('signupSubtitle')
                          : context.tr('loginSubtitle'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 30),
                    Form(
                      key: formKey,
                      child: Column(
                        children: [
                          if (signup) ...[
                            TextFormField(
                              controller: name,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? context.tr('enterFullName')
                                  : null,
                              decoration: InputDecoration(
                                labelText: context.tr('fullName'),
                                prefixIcon: const Icon(
                                  Icons.person_outline_rounded,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          TextFormField(
                            controller: email,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            validator: _validateEmail,
                            decoration: InputDecoration(
                              labelText: context.tr('emailAddress'),
                              prefixIcon: const Icon(
                                Icons.mail_outline_rounded,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: password,
                            obscureText: !showPassword,
                            textInputAction: signup
                                ? TextInputAction.next
                                : TextInputAction.done,
                            autofillHints: [
                              signup
                                  ? AutofillHints.newPassword
                                  : AutofillHints.password,
                            ],
                            validator: _validatePassword,
                            onFieldSubmitted: (_) => signup ? null : submit(),
                            decoration: InputDecoration(
                              labelText: context.tr('password'),
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                              ),
                              suffixIcon: IconButton(
                                tooltip: showPassword
                                    ? context.tr('hidePassword')
                                    : context.tr('showPassword'),
                                onPressed: () => setState(
                                  () => showPassword = !showPassword,
                                ),
                                icon: Icon(
                                  showPassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                            ),
                          ),
                          if (signup) ...[
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: confirmPassword,
                              obscureText: !showConfirmPassword,
                              textInputAction: TextInputAction.done,
                              validator: (value) => value != password.text
                                  ? context.tr('passwordsNoMatch')
                                  : null,
                              onFieldSubmitted: (_) => submit(),
                              decoration: InputDecoration(
                                labelText: context.tr('confirmPassword'),
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                ),
                                suffixIcon: IconButton(
                                  tooltip: showConfirmPassword
                                      ? context.tr('hidePassword')
                                      : context.tr('showPassword'),
                                  onPressed: () => setState(
                                    () => showConfirmPassword =
                                        !showConfirmPassword,
                                  ),
                                  icon: Icon(
                                    showConfirmPassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (!signup)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: busy ? null : resetPassword,
                          child: Text(context.tr('forgotPassword')),
                        ),
                      )
                    else
                      const SizedBox(height: 10),
                    if (widget.startupError != null ||
                        error != null ||
                        Firebase.apps.isEmpty)
                      _ErrorMessage(
                        message:
                            error ??
                            widget.startupError ??
                            context.tr('firebaseUnavailable'),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 56,
                      child: FilledButton(
                        onPressed: busy ? null : submit,
                        child: busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                signup
                                    ? context.tr('createAccount')
                                    : context.tr('signIn'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 54,
                      child: OutlinedButton.icon(
                        onPressed: busy ? null : continueAsGuest,
                        icon: const Icon(Icons.explore_outlined),
                        label: Text(context.tr('continueAsGuest')),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            signup
                                ? context.tr('alreadyHaveAccount')
                                : context.tr('newToApp'),
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: busy ? null : _switchMode,
                          child: Text(
                            signup
                                ? context.tr('signIn')
                                : context.tr('createAccount'),
                          ),
                        ),
                      ],
                    ),
                    if (!wide) ...[
                      const SizedBox(height: 20),
                      const _TrustNote(),
                    ],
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

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(56),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.deepGreen, AppTheme.emerald],
        ),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BrandMark(light: true),
          Spacer(),
          Icon(Icons.insights_rounded, color: Colors.white, size: 64),
          SizedBox(height: 28),
          Text(
            context.tr('brandHeadline'),
            style: TextStyle(
              color: Colors.white,
              fontSize: 38,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          SizedBox(height: 16),
          Text(
            context.tr('brandBody'),
            style: TextStyle(
              color: Color(0xFFD8F3E8),
              fontSize: 17,
              height: 1.6,
            ),
          ),
          Spacer(),
          _TrustNote(light: true),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.light = false});

  final bool light;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(
            'assets/logo.png',
            width: 44,
            height: 44,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'Smart Manager',
          style: TextStyle(
            color: light
                ? Colors.white
                : Theme.of(context).colorScheme.onSurface,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _TrustNote extends StatelessWidget {
  const _TrustNote({this.light = false});

  final bool light;

  @override
  Widget build(BuildContext context) {
    final color = light
        ? const Color(0xFFD8F3E8)
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.shield_outlined, size: 16, color: color),
        const SizedBox(width: 8),
        Text(
          context.tr('privacyNote'),
          style: TextStyle(color: color, fontSize: 12),
        ),
      ],
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF9D1CE)),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Color(0xFFB42318), height: 1.4),
      ),
    );
  }
}
