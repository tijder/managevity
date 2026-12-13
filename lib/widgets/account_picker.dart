import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../models/account.dart';
import '../providers/content_providers.dart';
import '../providers/session_provider.dart';
import '../router/app_router.dart';
import 'account_chip.dart';
import 'async_view.dart';
import 'confirm_action.dart';
import 'customer_avatar.dart';

/// Everyone who is signed in on this device, at the top of the "More" tab: the place to
/// choose whose personal pages to see and to add someone. One account is simply that
/// member's card (leading to their details) with "Add account" under it.
///
/// An account that cannot be chosen (signed out, or without a location) says so, leads to
/// the screen that fixes it, and can be removed from here; the selected one is signed out
/// at the bottom of the tab.
class AccountPicker extends ConsumerWidget {
  const AccountPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final session = ref.watch(sessionProvider).value ?? const SessionState();
    final selected = session.selected?.id;
    final router = context.router.root;
    // An account from before names were kept has none until it signs in again; the
    // selected one's is in its profile all the same.
    final profileName = ref.watch(userContentProvider).fresh?.customer.fullName;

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
      final chosen = account.id == selected;
      final label = account.name ?? (chosen ? profileName : null) ?? accountLabel(l10n, account);
      final String subtitle;
      if (account.needsLogin) {
        subtitle = l10n.accountNeedsLogin;
      } else if (account.location == null) {
        subtitle = l10n.accountNoLocation;
      } else {
        subtitle = account.location!.name;
      }
      final Widget trailing;
      if (!session.multiple) {
        trailing = const Icon(Icons.chevron_right);
      } else if (account.ready) {
        trailing = Icon(
          chosen ? Icons.radio_button_checked : Icons.radio_button_unchecked,
          color: chosen ? null : scheme.outline,
        );
      } else {
        trailing = IconButton(
          tooltip: l10n.accountSignOut(label),
          icon: const Icon(Icons.logout),
          onPressed: () => signOut(account),
        );
      }
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        // The photo only where it cannot be mistaken for someone else's: it is the
        // selected member's, and with several the colours are what tells them apart.
        leading: session.multiple
            ? AccountAvatar(account: account, radius: 20, tooltip: false)
            : CustomerAvatar(name: label, radius: 24),
        title: Text(label),
        subtitle: Text(subtitle, style: account.ready ? null : TextStyle(color: scheme.error)),
        titleTextStyle: chosen ? theme.textTheme.titleMedium : null,
        selected: chosen,
        selectedColor: scheme.onPrimaryContainer,
        selectedTileColor: scheme.primaryContainer,
        trailing: trailing,
        onTap: () {
          if (account.needsLogin) {
            router.push(LoginRoute(account: account.id));
          } else if (account.location == null) {
            router.push(LocationRoute(account: account.id));
          } else if (session.multiple) {
            ref.read(sessionProvider.notifier).select(account.id);
          } else {
            router.push(const ProfileRoute());
          }
        },
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final account in session.accounts) ...[tile(account), const Divider(height: 1)],
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            leading: SizedBox(
              width: session.multiple ? 40 : 48,
              child: const Icon(Icons.person_add_alt),
            ),
            title: Text(l10n.accountsAdd),
            onTap: () => router.push(LoginRoute(add: true)),
          ),
        ],
      ),
    );
  }
}
