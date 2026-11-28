import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../models/account.dart';
import '../providers/content_providers.dart';
import '../providers/services.dart';
import '../providers/session_provider.dart';
import '../providers/sync_provider.dart';
import '../router/app_router.dart';
import '../widgets/account_chip.dart';
import '../widgets/confirm_action.dart';
import '../widgets/customer_avatar.dart';
import '../widgets/responsive.dart';

@RoutePage()
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final session = ref.watch(sessionProvider).value;
    final location = session?.location;
    final accounts = session?.accounts ?? const <Account>[];
    final multiple = session?.multiple ?? false;
    final customer = ref.watch(userContentProvider).value?.customer;
    final router = context.router.root;
    final buttons = ref.watch(gymButtonsProvider).value ?? const [];
    final logo = ref.watch(gymLogoProvider).value;
    final selected = session?.selected?.id;
    final sync = selected == null ? null : ref.watch(syncProvider(selected)).value;
    final syncFailing = sync != null && sync.enabled && sync.lastError != null;

    Widget item(IconData icon, String title, PageRouteInfo route, {String? subtitle}) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => router.push(route),
    );

    // A group of tiles in a single card, with thin lines in between.
    Widget group(List<Widget> tiles) => Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, tile) in tiles.indexed) ...[
            if (i > 0) const Divider(height: 1, indent: 56),
            tile,
          ],
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabMore)),
      body: ResponsiveListView(
        children: [
          Card(
            color: scheme.primaryContainer,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => router.push(const ProfileRoute()),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CustomerAvatar(name: customer?.fullName),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customer?.fullName ?? l10n.moreProfile,
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                          if (location != null)
                            Text(
                              location.name,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Whose profile, membership and invoices the pages below are about.
                    if (multiple)
                      PopupMenuButton<String>(
                        tooltip: l10n.accountSwitch,
                        icon: Icon(Icons.swap_horiz, color: scheme.onPrimaryContainer),
                        onSelected: (id) => ref.read(sessionProvider.notifier).select(id),
                        itemBuilder: (context) => [
                          for (final account in accounts)
                            if (account.ready)
                              PopupMenuItem(
                                value: account.id,
                                child: Row(
                                  children: [
                                    AccountAvatar(account: account),
                                    const SizedBox(width: 12),
                                    Flexible(child: Text(accountLabel(l10n, account))),
                                    if (account.id == session?.selected?.id) ...[
                                      const SizedBox(width: 12),
                                      const Icon(Icons.check, size: 18),
                                    ],
                                  ],
                                ),
                              ),
                        ],
                      ),
                    Icon(Icons.chevron_right, color: scheme.onPrimaryContainer),
                  ],
                ),
              ),
            ),
          ),
          SectionTitle(l10n.moreSectionLessons),
          group([
            // A sync that fails does so out of sight (after a booking, in the background):
            // say it here, where it is passed on the way to anything else.
            if (syncFailing)
              ListTile(
                leading: Icon(Icons.sync_problem, color: scheme.error),
                title: Text(l10n.moreSync),
                subtitle: Text(l10n.syncFailing, style: TextStyle(color: scheme.error)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => router.push(const SyncSettingsRoute()),
              )
            else
              item(Icons.sync, l10n.moreSync, const SyncSettingsRoute()),
            item(Icons.favorite_border, l10n.moreFavourites, const FavouritesRoute()),
          ]),
          SectionTitle(l10n.moreSectionGym),
          group([
            if (logo != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  height: 56,
                  child: Image.memory(logo.bytes, errorBuilder: (_, _, _) => const SizedBox()),
                ),
              ),
            item(Icons.campaign_outlined, l10n.moreNews, NewsRoute(notifications: false)),
            item(Icons.notifications_none, l10n.moreNotifications, NewsRoute(notifications: true)),
            item(Icons.contact_support_outlined, l10n.moreContact, InfoRoute(rules: false)),
            item(Icons.gavel_outlined, l10n.moreRules, InfoRoute(rules: true)),
            // Links the gym put in its own app.
            for (final button in buttons)
              ListTile(
                leading: const Icon(Icons.link),
                title: Text(button.label),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => ref.read(openExternalProvider)(button.uri),
              ),
          ]),
          SectionTitle(l10n.moreSectionAccount),
          group([
            item(
              Icons.switch_account_outlined,
              l10n.accountsTitle,
              const AccountsRoute(),
              subtitle: l10n.accountsCount(accounts.length),
            ),
            item(Icons.card_membership, l10n.moreMemberships, const MembershipsRoute()),
            item(Icons.storefront_outlined, l10n.moreOffers, OffersRoute()),
            item(Icons.receipt_long_outlined, l10n.moreInvoices, const InvoicesRoute()),
            item(Icons.group_add_outlined, l10n.moreGuests, const GuestsRoute()),
            item(
              Icons.place_outlined,
              l10n.moreLocation,
              // Of the account this page is about, not of one that still has to choose.
              LocationRoute(account: session?.selected?.id),
              subtitle: location?.name,
            ),
          ]),
          SectionTitle(l10n.moreSectionApp),
          group([
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(l10n.moreAbout),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => router.push(const AboutRoute()),
            ),
            ListTile(
              leading: Icon(Icons.logout, color: scheme.error),
              title: Text(
                multiple && session?.selected != null
                    ? l10n.accountSignOut(accountLabel(l10n, session!.selected!))
                    : l10n.moreLogout,
                style: TextStyle(color: scheme.error),
              ),
              // Asked first: it sits at the bottom of a list you scroll with your thumb,
              // and it throws away the stored password and the offline copy.
              onTap: () async {
                final sure = await confirmAction(
                  context,
                  title: l10n.logoutConfirmTitle,
                  lines: [l10n.logoutConfirmBody],
                  confirmLabel: l10n.moreLogout,
                );
                if (!sure) return;
                await ref.read(sessionProvider.notifier).logout();
                // Someone else may still be signed in; their lessons stay on screen.
                final others = ref.read(sessionProvider).value?.ready ?? false;
                router.replaceAll([if (others) const MainRoute() else LoginRoute()]);
              },
            ),
          ]),
        ],
      ),
    );
  }
}
