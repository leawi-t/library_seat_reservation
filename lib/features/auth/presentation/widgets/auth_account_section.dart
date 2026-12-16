import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../domain/app_user.dart';
import '../auth_provider.dart';

class AuthAccountSection extends ConsumerStatefulWidget {
  const AuthAccountSection({super.key});

  @override
  ConsumerState<AuthAccountSection> createState() => _AuthAccountSectionState();
}

class _AuthAccountSectionState extends ConsumerState<AuthAccountSection> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isRegisterMode = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) return;

    final notifier = ref.read(authActionProvider.notifier);
    final success = _isRegisterMode
        ? await notifier.register(
            email: email,
            password: password,
            displayName: _nameController.text,
          )
        : await notifier.signIn(email: email, password: password);

    if (success && mounted) {
      _passwordController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final actionState = ref.watch(authActionProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Account', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        authState.when(
          loading: () => const Card(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
          error: (error, _) => Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text('Unable to load account state: $error'),
            ),
          ),
          data: (user) => user == null
              ? _buildSignedOutCard(context, actionState)
              : _buildSignedInCard(context, user, actionState.isLoading),
        ),
      ],
    );
  }

  Widget _buildSignedInCard(
    BuildContext context,
    AppUser user,
    bool isLoading,
  ) {
    final title = user.displayName.isNotEmpty ? user.displayName : user.email;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.account_circle_outlined),
        title: Text(title),
        subtitle: Text(user.email),
        trailing: OutlinedButton(
          onPressed: isLoading
              ? null
              : () => ref.read(authActionProvider.notifier).signOut(),
          child: const Text('Sign out'),
        ),
      ),
    );
  }

  Widget _buildSignedOutCard(
    BuildContext context,
    AsyncValue<void> actionState,
  ) {
    final error = actionState.error;
    final isLoading = actionState.isLoading;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isRegisterMode ? 'Create student account' : 'Sign in',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_isRegisterMode) ...[
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Display name (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) =>
                  ref.read(authActionProvider.notifier).clearError(),
              decoration: const InputDecoration(
                labelText: 'University email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _passwordController,
              obscureText: true,
              onChanged: (_) =>
                  ref.read(authActionProvider.notifier).clearError(),
              decoration: const InputDecoration(
                labelText: 'Password',
                border: OutlineInputBorder(),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                error.toString(),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                TextButton(
                  onPressed: isLoading
                      ? null
                      : () {
                          ref.read(authActionProvider.notifier).clearError();
                          setState(() => _isRegisterMode = !_isRegisterMode);
                        },
                  child: Text(
                    _isRegisterMode
                        ? 'Have an account? Sign in'
                        : 'Create account',
                  ),
                ),
                FilledButton(
                  onPressed: isLoading ? null : _submit,
                  child: Text(_isRegisterMode ? 'Register' : 'Sign in'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
