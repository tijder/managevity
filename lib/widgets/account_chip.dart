import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../models/account.dart';
import '../providers/session_provider.dart';

/// What to call [account] on screen: the member's name, else what was typed at sign-in,
/// else "Account 2".
String accountLabel(AppLocalizations l10n, Account account) =>
    account.label ?? l10n.accountNumbered(account.number);

String _initials(String name) => name
    .split(RegExp(r'[\s@.]+'))
    .where((w) => w.isNotEmpty)
    .map((w) => w[0])
    .take(2)
    .join()
    .toUpperCase();

/// The initials of an account on a colour of its own, to tell at a glance whose something
/// is. The colour follows the account's number, so it stays the same wherever it shows up.
class AccountAvatar extends StatelessWidget {
  const AccountAvatar({super.key, required this.account, this.radius = 12});

  final Account account;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (background, foreground) = switch ((account.number - 1) % 3) {
      0 => (scheme.primary, scheme.onPrimary),
      1 => (scheme.tertiary, scheme.onTertiary),
      _ => (scheme.secondary, scheme.onSecondary),
    };
    final label = accountLabel(context.l10n, account);
    final initials = account.label == null ? '${account.number}' : _initials(label);
    return Tooltip(
      message: label,
      child: CircleAvatar(
        radius: radius,
        backgroundColor: background,
        foregroundColor: foreground,
        child: Text(
          initials,
          style: TextStyle(color: foreground, fontSize: radius * 0.8, height: 1),
        ),
      ),
    );
  }
}

/// For the app bar of a personal page (profile, invoices, …): whose page this is. Nothing
/// at all while there is only one account.
class AccountAction extends ConsumerWidget {
  const AccountAction({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;
    final account = session?.selected;
    if (session == null || account == null || !session.multiple) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Semantics(
        label: context.l10n.accountShownFor(accountLabel(context.l10n, account)),
        child: AccountAvatar(account: account, radius: 14),
      ),
    );
  }
}
