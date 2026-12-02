import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models/user_profile.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/texts.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _ageController = TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      HapticFeedback.mediumImpact();

      final name = _nameController.text.trim();
      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();
      final age = int.parse(_ageController.text.trim());

      final storage = Provider.of<StorageService>(context, listen: false);

      final profile = UserProfile.withHashedPassword(
        name: name,
        email: email,
        plaintextPassword: password,
        age: age,
        isRegistered: true,
      );

      await storage.saveUserProfile(profile);

      if (mounted) {
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(Texts.get(context, 'error_fields')),
            backgroundColor: TerritorioColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: TerritorioColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Logo / Icon ──────────────────────────────────────────
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: TerritorioColors.primary.withAlpha(20),
                        shape: BoxShape.circle,
                        border: Border.all(color: TerritorioColors.primary, width: 2.0),
                      ),
                      child: const Icon(
                        Icons.explore_rounded,
                        color: TerritorioColors.primary,
                        size: 48,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Title & Subtitle ─────────────────────────────────────
                  Text(
                    Texts.get(context, 'app_name').toUpperCase(),
                    style: textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: TerritorioColors.textPrimary,
                      letterSpacing: 2.0,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    Texts.get(context, 'register_title'),
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: TerritorioColors.primary,
                      letterSpacing: 1.0,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 36),

                  // ── Name Field ───────────────────────────────────────────
                  TextFormField(
                    controller: _nameController,
                    style: const TextStyle(color: TerritorioColors.textPrimary),
                    decoration: InputDecoration(
                      labelText: Texts.get(context, 'name'),
                      labelStyle: const TextStyle(color: TerritorioColors.textSecondary),
                      prefixIcon: const Icon(Icons.person_rounded, color: TerritorioColors.primary),
                      filled: true,
                      fillColor: TerritorioColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: TerritorioColors.divider.withAlpha(100)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: TerritorioColors.primary),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return Texts.get(context, 'error_fields');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // ── Email Field ──────────────────────────────────────────
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(color: TerritorioColors.textPrimary),
                    decoration: InputDecoration(
                      labelText: Texts.get(context, 'email'),
                      labelStyle: const TextStyle(color: TerritorioColors.textSecondary),
                      prefixIcon: const Icon(Icons.email_rounded, color: TerritorioColors.primary),
                      filled: true,
                      fillColor: TerritorioColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: TerritorioColors.divider.withAlpha(100)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: TerritorioColors.primary),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty || !value.contains('@')) {
                        return Texts.get(context, 'error_fields');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // ── Password Field ───────────────────────────────────────
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    style: const TextStyle(color: TerritorioColors.textPrimary),
                    decoration: InputDecoration(
                      labelText: Texts.get(context, 'password'),
                      labelStyle: const TextStyle(color: TerritorioColors.textSecondary),
                      prefixIcon: const Icon(Icons.lock_rounded, color: TerritorioColors.primary),
                      filled: true,
                      fillColor: TerritorioColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: TerritorioColors.divider.withAlpha(100)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: TerritorioColors.primary),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty || value.length < 4) {
                        return Texts.get(context, 'error_fields');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // ── Age Field ────────────────────────────────────────────
                  TextFormField(
                    controller: _ageController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: TerritorioColors.textPrimary),
                    decoration: InputDecoration(
                      labelText: Texts.get(context, 'age'),
                      labelStyle: const TextStyle(color: TerritorioColors.textSecondary),
                      prefixIcon: const Icon(Icons.calendar_month_rounded, color: TerritorioColors.primary),
                      filled: true,
                      fillColor: TerritorioColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: TerritorioColors.divider.withAlpha(100)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: TerritorioColors.primary),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return Texts.get(context, 'error_fields');
                      }
                      final age = int.tryParse(value);
                      if (age == null || age <= 0) {
                        return Texts.get(context, 'error_age');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 32),

                  // ── Submit Button ────────────────────────────────────────
                  _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ElevatedButton(
                          onPressed: _submit,
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            Texts.get(context, 'submit_register'),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
