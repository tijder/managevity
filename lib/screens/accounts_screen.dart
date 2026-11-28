import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../models/account.dart';
import '../providers/session_provider.dart';
import '../router/app_router.dart';
import '../widgets/account_chip.dart';
import '../widgets/confirm_action.dart';
import '../widgets/responsive.dart';

/// Everyone who is signed in on this device: pick whose personal pages to see, add someone,
/// sign someone out or back in.
@RoutePage()
class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final session = ref.watch(sessionProvider).value ?? const SessionState();
    final selected = session.selected?.id;
    final router = context.router.root;

    Future<void> signOut(Account account) async {
      final sure = await confirmAction(
        context,
        title: l10n.accountSignOut(accountLabel(l10n, account)),
        lines: [l10n.logoutConfirmBody],
        confirmLabel: l10n.moreLogout,
      );
      if (!sure) return;
      await ref.read(sessionProvider.notifier).logout(account: account.id);
      if (!(ref.read(sessionProvider).value?.ready ?? false)) {
        router.replaceAll([LoginRoute()]);
      }
    }

    Widget tile(Account account) {
      final String subtitle;
      if (account.needsLogin) {
        subtitle = l10n.accountNeedsLogin;
      } else if (account.location == null) {
        subtitle = l10n.accountNoLocation;
      } else {
        subtitle = account.location!.name;
      }
      final attention = account.needsLogin || account.location == null;
      return ListTile(
        leading: AccountAvatar(account: account, radius: 20),
        title: Text(accountLabel(l10n, account)),
        subtitle: Text(subtitle, style: attention ? TextStyle(color: scheme.error) : null),
        selected: account.id == selected,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (account.id == selected) const Icon(Icons.check),
            IconButton(
              tooltip: l10n.accountSignOut(accountLabel(l10n, account)),
              icon: const Icon(Icons.logout),
              onPressed: () => signOut(account),
            ),
          ],
        ),
        onTap: () {
          if (account.needsLogin) {
            router.push(LoginRoute(account: account.id));
          } else if (account.location == null) {
            router.push(LocationRoute(account: account.id));
          } else {
            ref.read(sessionProvider.notifier).select(account.id);
          }
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountsTitle)),
      body: ResponsiveListView(
        maxWidth: 640,
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, account) in session.accounts.indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: 72),
                  tile(account),
                ],
              ],
            ),
          ),
          if (session.multiple)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(l10n.accountsHint, style: theme.textTheme.bodySmall),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              onPressed: () => router.push(LoginRoute(add: true)),
              icon: const Icon(Icons.person_add_alt),
              label: Text(l10n.accountsAdd),
            ),
          ),
        ],
      ),
    );
  }
}
