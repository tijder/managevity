// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

part of 'app_router.dart';

/// generated route for
/// [AboutScreen]
class AboutRoute extends PageRouteInfo<void> {
  const AboutRoute({List<PageRouteInfo>? children})
    : super(AboutRoute.name, initialChildren: children);

  static const String name = 'AboutRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const AboutScreen();
    },
  );
}

/// generated route for
/// [BusyScreen]
class BusyRoute extends PageRouteInfo<void> {
  const BusyRoute({List<PageRouteInfo>? children})
    : super(BusyRoute.name, initialChildren: children);

  static const String name = 'BusyRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return WrappedRoute(child: const BusyScreen());
    },
  );
}

/// generated route for
/// [GuestsScreen]
class GuestsRoute extends PageRouteInfo<void> {
  const GuestsRoute({List<PageRouteInfo>? children})
    : super(GuestsRoute.name, initialChildren: children);

  static const String name = 'GuestsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return WrappedRoute(child: const GuestsScreen());
    },
  );
}

/// generated route for
/// [InfoScreen]
class InfoRoute extends PageRouteInfo<InfoRouteArgs> {
  InfoRoute({Key? key, bool rules = false, List<PageRouteInfo>? children})
    : super(
        InfoRoute.name,
        args: InfoRouteArgs(key: key, rules: rules),
        rawQueryParams: {'rules': rules},
        initialChildren: children,
      );

  static const String name = 'InfoRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final queryParams = data.queryParams;
      final args = data.argsAs<InfoRouteArgs>(
        orElse: () => InfoRouteArgs(rules: queryParams.getBool('rules', false)),
      );
      return WrappedRoute(
        child: InfoScreen(key: args.key, rules: args.rules),
      );
    },
  );
}

class InfoRouteArgs {
  const InfoRouteArgs({this.key, this.rules = false});

  final Key? key;

  final bool rules;

  @override
  String toString() {
    return 'InfoRouteArgs{key: $key, rules: $rules}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! InfoRouteArgs) return false;
    return key == other.key && rules == other.rules;
  }

  @override
  int get hashCode => key.hashCode ^ rules.hashCode;
}

/// generated route for
/// [InvoicesScreen]
class InvoicesRoute extends PageRouteInfo<void> {
  const InvoicesRoute({List<PageRouteInfo>? children})
    : super(InvoicesRoute.name, initialChildren: children);

  static const String name = 'InvoicesRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return WrappedRoute(child: const InvoicesScreen());
    },
  );
}

/// generated route for
/// [LessonDetailScreen]
class LessonDetailRoute extends PageRouteInfo<LessonDetailRouteArgs> {
  LessonDetailRoute({
    Key? key,
    required int lessonId,
    int? location,
    List<PageRouteInfo>? children,
  }) : super(
         LessonDetailRoute.name,
         args: LessonDetailRouteArgs(
           key: key,
           lessonId: lessonId,
           location: location,
         ),
         rawPathParams: {'id': lessonId},
         rawQueryParams: {'location': location},
         initialChildren: children,
       );

  static const String name = 'LessonDetailRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final pathParams = data.inheritedPathParams;
      final queryParams = data.queryParams;
      final args = data.argsAs<LessonDetailRouteArgs>(
        orElse: () => LessonDetailRouteArgs(
          lessonId: pathParams.getInt('id'),
          location: queryParams.optInt('location'),
        ),
      );
      return LessonDetailScreen(
        key: args.key,
        lessonId: args.lessonId,
        location: args.location,
      );
    },
  );
}

class LessonDetailRouteArgs {
  const LessonDetailRouteArgs({
    this.key,
    required this.lessonId,
    this.location,
  });

  final Key? key;

  final int lessonId;

  final int? location;

  @override
  String toString() {
    return 'LessonDetailRouteArgs{key: $key, lessonId: $lessonId, location: $location}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! LessonDetailRouteArgs) return false;
    return key == other.key &&
        lessonId == other.lessonId &&
        location == other.location;
  }

  @override
  int get hashCode => key.hashCode ^ lessonId.hashCode ^ location.hashCode;
}

/// generated route for
/// [LocationScreen]
class LocationRoute extends PageRouteInfo<LocationRouteArgs> {
  LocationRoute({Key? key, String? account, List<PageRouteInfo>? children})
    : super(
        LocationRoute.name,
        args: LocationRouteArgs(key: key, account: account),
        rawQueryParams: {'account': account},
        initialChildren: children,
      );

  static const String name = 'LocationRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final queryParams = data.queryParams;
      final args = data.argsAs<LocationRouteArgs>(
        orElse: () =>
            LocationRouteArgs(account: queryParams.optString('account')),
      );
      return LocationScreen(key: args.key, account: args.account);
    },
  );
}

class LocationRouteArgs {
  const LocationRouteArgs({this.key, this.account});

  final Key? key;

  final String? account;

  @override
  String toString() {
    return 'LocationRouteArgs{key: $key, account: $account}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! LocationRouteArgs) return false;
    return key == other.key && account == other.account;
  }

  @override
  int get hashCode => key.hashCode ^ account.hashCode;
}

/// generated route for
/// [LoginScreen]
class LoginRoute extends PageRouteInfo<LoginRouteArgs> {
  LoginRoute({
    Key? key,
    String? account,
    bool add = false,
    List<PageRouteInfo>? children,
  }) : super(
         LoginRoute.name,
         args: LoginRouteArgs(key: key, account: account, add: add),
         rawQueryParams: {'account': account, 'add': add},
         initialChildren: children,
       );

  static const String name = 'LoginRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final queryParams = data.queryParams;
      final args = data.argsAs<LoginRouteArgs>(
        orElse: () => LoginRouteArgs(
          account: queryParams.optString('account'),
          add: queryParams.getBool('add', false),
        ),
      );
      return LoginScreen(key: args.key, account: args.account, add: args.add);
    },
  );
}

class LoginRouteArgs {
  const LoginRouteArgs({this.key, this.account, this.add = false});

  final Key? key;

  final String? account;

  final bool add;

  @override
  String toString() {
    return 'LoginRouteArgs{key: $key, account: $account, add: $add}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! LoginRouteArgs) return false;
    return key == other.key && account == other.account && add == other.add;
  }

  @override
  int get hashCode => key.hashCode ^ account.hashCode ^ add.hashCode;
}

/// generated route for
/// [MainScreen]
class MainRoute extends PageRouteInfo<void> {
  const MainRoute({List<PageRouteInfo>? children})
    : super(MainRoute.name, initialChildren: children);

  static const String name = 'MainRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const MainScreen();
    },
  );
}

/// generated route for
/// [MembershipsScreen]
class MembershipsRoute extends PageRouteInfo<void> {
  const MembershipsRoute({List<PageRouteInfo>? children})
    : super(MembershipsRoute.name, initialChildren: children);

  static const String name = 'MembershipsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return WrappedRoute(child: const MembershipsScreen());
    },
  );
}

/// generated route for
/// [MoreScreen]
class MoreRoute extends PageRouteInfo<void> {
  const MoreRoute({List<PageRouteInfo>? children})
    : super(MoreRoute.name, initialChildren: children);

  static const String name = 'MoreRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const MoreScreen();
    },
  );
}

/// generated route for
/// [MyLessonsScreen]
class MyLessonsRoute extends PageRouteInfo<MyLessonsRouteArgs> {
  MyLessonsRoute({Key? key, String? tab, List<PageRouteInfo>? children})
    : super(
        MyLessonsRoute.name,
        args: MyLessonsRouteArgs(key: key, tab: tab),
        rawQueryParams: {'tab': tab},
        initialChildren: children,
      );

  static const String name = 'MyLessonsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final queryParams = data.queryParams;
      final args = data.argsAs<MyLessonsRouteArgs>(
        orElse: () => MyLessonsRouteArgs(tab: queryParams.optString('tab')),
      );
      return MyLessonsScreen(key: args.key, tab: args.tab);
    },
  );
}

class MyLessonsRouteArgs {
  const MyLessonsRouteArgs({this.key, this.tab});

  final Key? key;

  final String? tab;

  @override
  String toString() {
    return 'MyLessonsRouteArgs{key: $key, tab: $tab}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! MyLessonsRouteArgs) return false;
    return key == other.key && tab == other.tab;
  }

  @override
  int get hashCode => key.hashCode ^ tab.hashCode;
}

/// generated route for
/// [NewsScreen]
class NewsRoute extends PageRouteInfo<NewsRouteArgs> {
  NewsRoute({
    Key? key,
    bool notifications = false,
    List<PageRouteInfo>? children,
  }) : super(
         NewsRoute.name,
         args: NewsRouteArgs(key: key, notifications: notifications),
         rawQueryParams: {'notifications': notifications},
         initialChildren: children,
       );

  static const String name = 'NewsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final queryParams = data.queryParams;
      final args = data.argsAs<NewsRouteArgs>(
        orElse: () => NewsRouteArgs(
          notifications: queryParams.getBool('notifications', false),
        ),
      );
      return WrappedRoute(
        child: NewsScreen(key: args.key, notifications: args.notifications),
      );
    },
  );
}

class NewsRouteArgs {
  const NewsRouteArgs({this.key, this.notifications = false});

  final Key? key;

  final bool notifications;

  @override
  String toString() {
    return 'NewsRouteArgs{key: $key, notifications: $notifications}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! NewsRouteArgs) return false;
    return key == other.key && notifications == other.notifications;
  }

  @override
  int get hashCode => key.hashCode ^ notifications.hashCode;
}

/// generated route for
/// [OffersScreen]
class OffersRoute extends PageRouteInfo<OffersRouteArgs> {
  OffersRoute({Key? key, int? upgradeFrom, List<PageRouteInfo>? children})
    : super(
        OffersRoute.name,
        args: OffersRouteArgs(key: key, upgradeFrom: upgradeFrom),
        rawQueryParams: {'upgradeFrom': upgradeFrom},
        initialChildren: children,
      );

  static const String name = 'OffersRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final queryParams = data.queryParams;
      final args = data.argsAs<OffersRouteArgs>(
        orElse: () =>
            OffersRouteArgs(upgradeFrom: queryParams.optInt('upgradeFrom')),
      );
      return WrappedRoute(
        child: OffersScreen(key: args.key, upgradeFrom: args.upgradeFrom),
      );
    },
  );
}

class OffersRouteArgs {
  const OffersRouteArgs({this.key, this.upgradeFrom});

  final Key? key;

  final int? upgradeFrom;

  @override
  String toString() {
    return 'OffersRouteArgs{key: $key, upgradeFrom: $upgradeFrom}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! OffersRouteArgs) return false;
    return key == other.key && upgradeFrom == other.upgradeFrom;
  }

  @override
  int get hashCode => key.hashCode ^ upgradeFrom.hashCode;
}

/// generated route for
/// [ProfileScreen]
class ProfileRoute extends PageRouteInfo<void> {
  const ProfileRoute({List<PageRouteInfo>? children})
    : super(ProfileRoute.name, initialChildren: children);

  static const String name = 'ProfileRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return WrappedRoute(child: const ProfileScreen());
    },
  );
}

/// generated route for
/// [ScheduleScreen]
class ScheduleRoute extends PageRouteInfo<void> {
  const ScheduleRoute({List<PageRouteInfo>? children})
    : super(ScheduleRoute.name, initialChildren: children);

  static const String name = 'ScheduleRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const ScheduleScreen();
    },
  );
}

/// generated route for
/// [SyncSettingsScreen]
class SyncSettingsRoute extends PageRouteInfo<void> {
  const SyncSettingsRoute({List<PageRouteInfo>? children})
    : super(SyncSettingsRoute.name, initialChildren: children);

  static const String name = 'SyncSettingsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return WrappedRoute(child: const SyncSettingsScreen());
    },
  );
}
