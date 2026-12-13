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
  const AccountAvatar({super.key, required this.account, this.radius = 12, this.tooltip = true});

  final Account account;
  final double radius;

  /// Off where the name is written next to it, or where something around it has a tooltip
  /// of its own.
  final bool tooltip;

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
    final avatar = CircleAvatar(
      radius: radius,
      backgroundColor: background,
      foregroundColor: foreground,
      child: Text(
        initials,
        style: TextStyle(color: foreground, fontSize: radius * 0.8, height: 1),
      ),
    );
    return tooltip ? Tooltip(message: label, child: avatar) : avatar;
  }
}

/// For the app bar of a personal page (profile, invoices, …): whose page this is, and a
/// menu to see the same page for someone else. Nothing at all while there is only one
/// account.
///
/// The page must be wrapped in an [AccountScope], or what it keeps in its State would
/// outlive the switch.
class AccountAction extends ConsumerWidget {
  const AccountAction({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;
    final account = session?.selected;
    if (session == null || account == null || !session.multiple) return const SizedBox.shrink();
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    // The name next to it only where there is room: a phone's app bar has the title too.
    final roomy = MediaQuery.sizeOf(context).width >= 600;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Semantics(
        label: l10n.accountShownFor(accountLabel(l10n, account)),
        child: PopupMenuButton<String>(
          tooltip: l10n.accountSwitch,
          onSelected: (id) => ref.read(sessionProvider.notifier).select(id),
          itemBuilder: (context) => [
            for (final other in session.accounts)
              if (other.ready)
                PopupMenuItem(
                  value: other.id,
                  child: Row(
                    children: [
                      AccountAvatar(account: other, tooltip: false),
                      const SizedBox(width: 12),
                      Flexible(child: Text(accountLabel(l10n, other))),
                      const SizedBox(width: 12),
                      Icon(
                        other.id == account.id
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        size: 18,
                        color: other.id == account.id ? scheme.primary : scheme.outline,
                      ),
                    ],
                  ),
                ),
          ],
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 0, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AccountAvatar(account: account, radius: 14, tooltip: false),
                if (roomy) ...[
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 200),
                    child: Text(
                      accountLabel(l10n, account),
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ],
                const Icon(Icons.arrow_drop_down),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Around a personal page: starts it afresh when another account is selected, so nothing a
/// State holds (a form's text, an id read once, a choice that was ticked) carries over
/// from one member to the next. A page hands it out through `AutoRouteWrapper`.
class AccountScope extends ConsumerWidget {
  const AccountScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      KeyedSubtree(key: ValueKey(ref.watch(selectedAccountIdProvider)), child: child);
}
