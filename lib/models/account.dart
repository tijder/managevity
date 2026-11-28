import '../utils/json.dart';
import 'location.dart';

/// One signed-in member. Several can be signed in side by side (a household, or one person
/// with two gyms); each has its own session, location, cache and calendar sync.
class Account {
  const Account({
    required this.id,
    this.user = '',
    this.name,
    this.location,
    this.demo = false,
    this.needsLogin = false,
  });

  /// The first account on a device. Its calendar events keep the UID format from before
  /// there were accounts, so nothing that is already in a calendar gets written twice.
  static const firstId = 'a1';

  /// Local and never reused (`a1`, `a2`, …): storage keys and calendar UIDs hang off it.
  final String id;

  /// What was typed at sign-in. Empty for an account from before the app kept this, until
  /// that account signs in again.
  final String user;

  /// The member's name as the gym has it; null until it has been fetched.
  final String? name;

  final Location? location;

  /// Signed in to the in-app demo server rather than a real gym.
  final bool demo;

  /// The session is gone or was refused and there is no stored password to renew it with.
  /// Not stored: it follows from whether there is a session.
  final bool needsLogin;

  /// Signed in and with a location: its lessons can be fetched.
  bool get ready => !needsLogin && location != null;

  /// What to call this account on screen; null when nothing is known about it yet.
  String? get label => name ?? (user.isEmpty ? null : user);

  /// The number in [id], for "Account 2" when there is no name to show.
  int get number => int.tryParse(id.substring(1)) ?? 1;

  Account copyWith({
    String? user,
    String? name,
    Location? location,
    bool? demo,
    bool? needsLogin,
  }) => Account(
    id: id,
    user: user ?? this.user,
    name: name ?? this.name,
    location: location ?? this.location,
    demo: demo ?? this.demo,
    needsLogin: needsLogin ?? this.needsLogin,
  );

  Json toJson() => {
    'id': id,
    'user': user,
    'name': name,
    'locationId': location?.id,
    'locationName': location?.name,
    'demo': demo,
  };

  static Account? tryFromJson(Json json) {
    final id = asString(json['id']);
    if (id == null) return null;
    final locationId = asInt(json['locationId']);
    return Account(
      id: id,
      user: asString(json['user']) ?? '',
      name: asString(json['name']),
      location: locationId == null
          ? null
          : Location(id: locationId, name: asString(json['locationName']) ?? '$locationId'),
      demo: asBool(json['demo']),
    );
  }
}
