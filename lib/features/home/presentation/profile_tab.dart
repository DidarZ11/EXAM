import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/nova_theme.dart';
import '../../../core/config/firebase_services.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../account/data/account_repository.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../../auth/presentation/auth_screen.dart';
import '../../catalog/presentation/basket_cubit.dart';
import '../../catalog/presentation/preview_product.dart';
import '../../notifications/push_cubit.dart';
import '../../notifications/push_tile.dart';
import 'catalog_controls.dart';
import 'tab_page.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({
    required this.signedIn,
    required this.state,
    required this.snapshot,
    required this.purchased,
    required this.profile,
    required this.recipient,
    required this.onRecipient,
    required this.push,
    required this.edit,
    required this.orders,
    required this.logout,
    required this.openTab,
    super.key,
  });
  final bool signedIn;
  final BasketState state;
  final AsyncSnapshot<List<Order>> snapshot;
  final List<Product> purchased;
  final Stream<Recipient>? profile;
  final Recipient recipient;
  final ValueChanged<Recipient> onRecipient;
  final PushCubit? push;
  final VoidCallback edit;
  final VoidCallback orders;
  final VoidCallback logout;
  final ValueChanged<int> openTab;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final auth = context.watch<AuthCubit>().state;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return TabPage(4, [
      const SizedBox(height: 24),
      const CircleAvatar(
        radius: 40,
        backgroundColor: NovaTheme.lime,
        child: Icon(Icons.person_outline, color: NovaTheme.ink, size: 42),
      ),
      const SizedBox(height: 12),
      Text(
        auth.account?.email ?? l.guest,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 16),
      if (auth.account == null) ...[
        if (FirebaseServices.syncEnabled)
          Text(l.authHint, textAlign: TextAlign.center),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: () => AuthScreen.open(context),
          icon: const Icon(Icons.login),
          label: Text('${l.signIn} / ${l.signUp}'),
        ),
      ],
      const SizedBox(height: 12),
      if (signedIn) ...[
        StreamBuilder<Recipient>(
          stream: profile,
          builder: (context, snapshot) {
            if (snapshot.hasData) onRecipient(snapshot.data!);
            final recipient = snapshot.data ?? this.recipient;
            return ListTile(
              leading: const Icon(Icons.manage_accounts_outlined),
              title: Text(l.editProfile),
              subtitle: snapshot.hasError
                  ? Text(l.syncError)
                  : recipient.name.isEmpty
                  ? null
                  : Text('${recipient.name} · ${recipient.city}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: edit,
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.receipt_long_outlined),
          title: Text(l.purchases),
          subtitle: Text(
            snapshot.hasError
                ? l.syncError
                : "${l.bought} · ${purchased.length}",
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: orders,
        ),
      ],
      for (final (id, icon, label) in [
        (2, Icons.favorite_border, l.favorites),
        (3, Icons.shopping_bag_outlined, l.cart),
      ])
        ListTile(
          leading: Icon(icon),
          title: Text(label),
          trailing: Text('${id == 2 ? state.likes.length : state.count}  ›'),
          onTap: () => openTab(id),
        ),
      if (push != null) PushTile(push!),
      ListTile(
        leading: const Icon(Icons.language),
        title: Text(l.language),
        subtitle: Text(languages[l.localeName]!),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => pickLanguage(context),
      ),
      SwitchListTile(
        secondary: const Icon(Icons.dark_mode_outlined),
        title: Text(l.dark),
        value: dark,
        onChanged: context.read<SettingsCubit>().setDark,
      ),
      const Divider(height: 40),
      const SyncNote(),
      if (auth.account != null) ...[
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: auth.busy ? null : logout,
          icon: const Icon(Icons.logout),
          label: Text(l.signOut),
        ),
        if (auth.error != null) Text(l.authFailed),
      ],
    ]);
  }
}
