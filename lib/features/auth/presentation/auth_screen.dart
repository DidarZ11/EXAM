import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../app/theme/nova_theme.dart';
import 'auth_cubit.dart';
import '../../../core/config/firebase_services.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  static void open(BuildContext context) {
    final auth = context.read<AuthCubit>();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            BlocProvider.value(value: auth, child: const AuthScreen()),
      ),
    );
  }

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(),
      password = TextEditingController(),
      confirmation = TextEditingController();
  bool register = false, hidden = true, attempted = false;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => attempted = true);
    final ok = await context.read<AuthCubit>().submit(
      email.text,
      password.text,
      register: register,
    );
    if (mounted && ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = context.watch<AuthCubit>().state;
    final error = switch (state.error) {
      'invalid-email' => l.badEmail,
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' ||
      'invalid-login-credentials' => l.invalidLogin,
      'email-already-in-use' => l.taken,
      'weak-password' => l.weak,
      'too-many-requests' => l.limited,
      'network-request-failed' => l.networkError,
      _ => l.authFailed,
    };
    InputDecoration field(String label, IconData icon) => InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
      border: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: BorderRadius.circular(16),
      ),
    );
    return PopScope(
      canPop: !state.busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.account),
          automaticallyImplyLeading: !state.busy,
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: CircleAvatar(
                          radius: 30,
                          backgroundColor: NovaTheme.lime,
                          child: Icon(
                            Icons.local_mall_outlined,
                            size: 32,
                            color: NovaTheme.ink,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        register ? l.createAccount : l.signIn,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (FirebaseServices.syncEnabled) Text(l.authHint),
                      const SizedBox(height: 20),
                      SegmentedButton<bool>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(value: false, label: Text(l.signIn)),
                          ButtonSegment(value: true, label: Text(l.signUp)),
                        ],
                        selected: {register},
                        onSelectionChanged: state.busy
                            ? null
                            : (s) {
                                final saved = email.text;
                                form.currentState!.reset();
                                email.text = saved;
                                setState(() {
                                  register = s.first;
                                  attempted = false;
                                  hidden = true;
                                });
                              },
                      ),
                      const SizedBox(height: 22),
                      TextFormField(
                        controller: email,
                        enabled: !state.busy,
                        autocorrect: false,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: field(l.email, Icons.alternate_email),
                        validator: (s) =>
                            RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                .hasMatch(s?.trim() ?? '')
                            ? null
                            : l.badEmail,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: password,
                        enabled: !state.busy,
                        obscureText: hidden,
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: register
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onFieldSubmitted: register ? null : (_) => submit(),
                        decoration: field(l.password, Icons.lock_outline)
                            .copyWith(
                              suffixIcon: IconButton(
                                tooltip: hidden
                                    ? l.showPassword
                                    : l.hidePassword,
                                icon: Icon(
                                  hidden
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () =>
                                    setState(() => hidden = !hidden),
                              ),
                            ),
                        validator: (s) =>
                            (s?.length ?? 0) < 6 ? l.badPassword : null,
                      ),
                      if (register) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: confirmation,
                          enabled: !state.busy,
                          obscureText: hidden,
                          autocorrect: false,
                          enableSuggestions: false,
                          onFieldSubmitted: (_) => submit(),
                          decoration: field(
                            l.confirmPassword,
                            Icons.lock_outline,
                          ),
                          validator: (s) =>
                              s != password.text ? l.noMatch : null,
                        ),
                      ],
                      if (attempted && state.error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            error,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: state.busy ? null : submit,
                        child: state.busy
                            ? const SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(register ? l.createAccount : l.signIn),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        l.guestData,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
