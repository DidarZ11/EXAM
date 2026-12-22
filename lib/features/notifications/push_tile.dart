import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import 'push_cubit.dart';

class PushTile extends StatelessWidget {
  const PushTile(this.push, {super.key});
  final PushCubit push;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocBuilder<PushCubit, PushStatus>(
      bloc: push,
      builder: (context, state) {
        final on = state == PushStatus.on;
        return ListTile(
          leading: Icon(
            on
                ? Icons.notifications_active_outlined
                : Icons.notifications_none_rounded,
          ),
          title: Text(l.notifications),
          subtitle: Text(switch (state) {
            PushStatus.on => l.pushOn,
            PushStatus.blocked => l.pushBlocked,
            PushStatus.error => l.pushError,
            _ => l.pushHint,
          }),
          trailing: switch (state) {
            PushStatus.busy => const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            PushStatus.blocked => IconButton(
              tooltip: l.pushSettings,
              icon: const Icon(Icons.settings_outlined),
              onPressed: () =>
                  const MethodChannel('nova/notifications')
                      .invokeMethod<void>('settings'),
            ),
            PushStatus.error => IconButton(
              tooltip: l.retry,
              icon: const Icon(Icons.refresh),
              onPressed: push.enable,
            ),
            _ => Switch(
              value: on,
              onChanged: (value) {
                if (value) {
                  push.enable();
                } else {
                  push.disable();
                }
              },
            ),
          },
        );
      },
    );
  }
}
