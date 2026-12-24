import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../../catalog/presentation/basket_cubit.dart';
import '../../catalog/presentation/preview_product.dart';
import 'store_widgets.dart';

typedef OpenCatalog = void Function([Category? category]);

class TabPage extends StatelessWidget {
  const TabPage(
    this.id,
    this.children, {
    this.controller,
    this.onRefresh,
    super.key,
  });
  final int id;
  final List<Widget> children;
  final ScrollController? controller;
  final RefreshCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final refresh = onRefresh;
    final scroll = CustomScrollView(
      physics: refresh != null ? const AlwaysScrollableScrollPhysics() : null,
      key: PageStorageKey(id),
      primary: false,
      controller: controller,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          sliver: SliverMainAxisGroup(
            slivers: [
              for (final child in children)
                if (child is ProductGrid)
                  child
                else
                  SliverToBoxAdapter(child: child),
            ],
          ),
        ),
      ],
    );
    if (refresh == null) return scroll;
    return RefreshIndicator(onRefresh: refresh, child: scroll);
  }
}

class EmptyTab extends StatelessWidget {
  const EmptyTab(
    this.icon,
    this.title,
    this.action,
    this.onPressed, {
    super.key,
  });
  final IconData icon;
  final String title, action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 72),
    child: Column(
      children: [
        Icon(icon, size: 56),
        const SizedBox(height: 18),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        FilledButton(onPressed: onPressed, child: Text(action)),
      ],
    ),
  );
}

class StoreSearch extends StatelessWidget {
  const StoreSearch({
    this.controller,
    this.focus,
    this.onTap,
    this.onChanged,
    this.onClear,
    super.key,
  });
  final TextEditingController? controller;
  final FocusNode? focus;
  final VoidCallback? onTap, onClear;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TextField(
      readOnly: controller == null,
      controller: controller,
      focusNode: focus,
      onTap: onTap,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: l.search,
        filled: true,
        fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: onClear != null
            ? IconButton(
                onPressed: onClear,
                tooltip: l.clearSearch,
                icon: const Icon(Icons.close),
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }
}

class SyncNote extends StatelessWidget {
  const SyncNote({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sync = context.watch<BasketCubit>().state.sync;
    final auth = context.watch<AuthCubit>().state;
    return sync == SyncStatus.error
        ? TextButton.icon(
            onPressed: context.read<BasketCubit>().connect,
            icon: const Icon(Icons.refresh),
            label: Text('${l.syncError}. ${l.retry}'),
          )
        : Text(
            switch (sync) {
              SyncStatus.guest =>
                auth.account == null ? l.guestData : l.preview,
              SyncStatus.synced => l.synced,
              _ => l.syncing,
            },
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          );
  }
}
