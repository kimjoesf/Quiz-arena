import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/validators.dart';
import 'auth_view_model.dart';

// Sends a Firebase password-reset email.
class RecoverScreen extends StatefulWidget {
  const RecoverScreen({super.key});

  @override
  State<RecoverScreen> createState() => _RecoverScreenState();
}

class _RecoverScreenState extends State<RecoverScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await context.read<AuthViewModel>().sendPasswordReset(
      _email.text,
    );
    if (mounted) setState(() => _sent = ok);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final s = context.spacing;
    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(s.lg),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: s.maxContentWidth),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Enter your email and we will send you a link to choose a new password.',
                    style: context.text.bodyLarge,
                  ),
                  SizedBox(height: s.lg),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: Validators.email,
                  ),
                  if (auth.error != null)
                    Padding(
                      padding: EdgeInsets.only(top: s.sm),
                      child: Text(
                        auth.error!,
                        style: context.text.bodyMedium?.copyWith(
                          color: context.colors.error,
                        ),
                      ),
                    ),
                  if (_sent)
                    Padding(
                      padding: EdgeInsets.only(top: s.sm),
                      child: Text(
                        'Email sent. Check your inbox.',
                        style: context.text.bodyMedium?.copyWith(
                          color: context.quizColors.success,
                        ),
                      ),
                    ),
                  SizedBox(height: s.lg),
                  FilledButton(
                    onPressed: auth.busy ? null : _submit,
                    child: const Text('Send reset link'),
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
