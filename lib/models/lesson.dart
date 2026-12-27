import 'package:clock/clock.dart';

import '../utils/json.dart';

/// A single lesson. The API supplies the same lesson at three levels of detail (row in a
/// list, LessonDefinition, LessonById); everything the thin variants lack is nullable.
class Lesson {
  const Lesson({
    required this.id,
    required this.description,
    required this.startUtc,
    required this.endUtc,
    required this.bookingStatus,
    this.locationId,
    this.locationName,
    this.room,
    this.activity,
    this.group,
    this.trainer,
    this.additionalInformation,
    this.color,
    this.participants,
    this.maximumParticipants,
    this.minimumParticipants,
    this.full = false,
    this.liked = false,
    this.canUseWaitingList = false,
    this.amount,
    this.warning,
    this.thirdPartyId,
    this.gymStart,
    this.gymEnd,
  });

  final int id;
  final String description;
  final DateTime startUtc;
  final DateTime endUtc;
  final BookingStatus bookingStatus;
  final int? locationId;
  final String? locationName;
  final String? room;
  final String? activity;
  final String? group;
  final String? trainer;
  final String? additionalInformation;
  final String? color;

  /// How many people are booked. The API calls it `SpotsInt`, but it counts the spots
  /// *taken*: across 231 lessons of a real schedule (probe, 22-09-2026) `Full` was true
  /// exactly when it equalled `MaximumParticipants`, and it was never higher.
  final int? participants;
  final int? maximumParticipants;
  final int? minimumParticipants;
  final bool full;
  final bool liked;
  final bool canUseWaitingList;

  /// What the lesson costs if it has to be bought individually, as the API formats it.
  final String? amount;
  final String? warning;
  final String? thirdPartyId;

  /// Start and end on the gym's own clock (`LessonStartTime`), as wall-clock values: the
  /// lists carry them, a single lesson does not. Null when the server did not send them.
  final DateTime? gymStart;
  final DateTime? gymEnd;

  /// When the lesson is, to show and to sort into days: on the gym's clock when the server
  /// said what that reads, otherwise on this device's. They only differ for someone who is
  /// in another time zone than their gym — who should still read "19:00", the time on the
  /// wall there. Anything about *now* (is it over, the calendar) uses the UTC instants.
  DateTime get start => gymStart ?? startUtc.toLocal();
  DateTime get end => gymEnd ?? endUtc.toLocal();

  /// This lesson with the gym's clock times of [other], when that is the same lesson at
  /// the same moment: for the detailed variant, which lacks them.
  Lesson keepingGymTimeOf(Lesson? other) =>
      gymStart == null && other?.gymStart != null && other!.startUtc == startUtc
      ? copyWith(gymStart: other.gymStart, gymEnd: other.gymEnd)
      : this;

  /// A wall-clock time from the server, accepted only if it can be the same instant as
  /// [utc] in some time zone (whole quarters, at most fourteen hours off).
  static DateTime? _wallTime(Object? value, DateTime utc) {
    final wall = asDateTime(value);
    if (wall == null || wall.isUtc) return null;
    final offset = DateTime.utc(
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
      wall.second,
    ).difference(utc);
    return offset.inMinutes.abs() <= 14 * 60 && offset.inSeconds % 900 == 0 ? wall : null;
  }

  /// The instant of a time on the gym's clock, which is [gymAhead] ahead of this device's.
  static DateTime? _instant(Object? value, Duration gymAhead) =>
      asDateTime(value)?.toUtc().subtract(gymAhead);

  /// How far the gym's clock is ahead of this device's at the start of the lesson; null
  /// when the server did not say what the gym's clock reads.
  Duration? get gymAhead {
    final gym = gymStart;
    if (gym == null) return null;
    DateTime flat(DateTime d) => DateTime.utc(d.year, d.month, d.day, d.hour, d.minute, d.second);
    return flat(gym).difference(flat(startUtc.toLocal()));
  }

  static String _wallText(DateTime d) {
    String p(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${p(d.month)}-${p(d.day)} ${p(d.hour)}:${p(d.minute)}:${p(d.second)}';
  }

  bool get isPast => endUtc.isBefore(clock.now().toUtc());

  /// Under way or over: still listed, but no longer something to book or cancel.
  bool get hasStarted => startUtc.isBefore(clock.now().toUtc());

  /// Spots still free; null when the maximum or the count is unknown.
  int? get spotsLeft => participants == null || maximumParticipants == null
      ? null
      : (maximumParticipants! - participants!).clamp(0, maximumParticipants!);

  /// Full according to the server, or by the numbers.
  bool get isFull => full || spotsLeft == 0;

  /// Null if the JSON is not a usable lesson (no id or no times).
  ///
  /// The favourites (`GetLikedLessons`, seen 27-12-2026) carry no UTC times, only the
  /// gym's clock, and zeros for the counts. The instant is then taken as if the gym's clock
  /// were this device's: right unless someone is in another time zone than their gym.
  ///
  /// [gymAhead] is how far the gym's clock is ahead of this device's, when that is known
  /// from another list (see [Lesson.gymAhead]).
  static Lesson? tryFromJson(Json json, {Duration gymAhead = Duration.zero}) {
    final id = asInt(json['LessonId']) ?? asInt(json['_id']);
    final start =
        asDateTime(json['UTCStartTime'], assumeUtc: true) ??
        _instant(json['LessonStartTime'], gymAhead);
    final end =
        asDateTime(json['UTCEndTime'], assumeUtc: true) ??
        _instant(json['LessonEndTime'], gymAhead);
    if (id == null || start == null || end == null) return null;
    // A lesson for nobody does not exist: a maximum of zero means the list left the counts out.
    final maximum = asInt(json['MaximumParticipants']);
    final counted = maximum != 0;
    return Lesson(
      id: id,
      description: asString(json['Description']) ?? asString(json['Activity']) ?? '',
      startUtc: start,
      endUtc: end,
      bookingStatus: BookingStatus(asString(json['BookingStatus']) ?? ''),
      locationId: asInt(json['LocationID']) ?? asInt(json['LocationId']),
      locationName: asString(json['LocationName']),
      room: asString(json['Location']),
      activity: asString(json['Activity']),
      group: asString(json['Group']),
      trainer: asString(json['Trainer']),
      additionalInformation: asString(json['AdditionalInformation']) ?? asString(json['ExtraInfo']),
      color: asString(json['LessonColor']),
      participants: counted ? asInt(json['SpotsInt']) : null,
      maximumParticipants: counted ? maximum : null,
      minimumParticipants: asInt(json['MinimumParticipants']),
      full: asBool(json['Full']),
      liked: asBool(json['LikedLesson']),
      canUseWaitingList: asBool(json['CanUseWaitingList']),
      amount: asString(json['AmountAsString']) ?? asString(json['AmountString']),
      warning: json['Warning'] is String ? asString(json['Warning']) : null,
      thirdPartyId: asString(json['ThirdPartyId']),
      gymStart: _wallTime(json['LessonStartTime'], start),
      gymEnd: _wallTime(json['LessonEndTime'], end),
    );
  }

  Json toJson() => {
    'LessonId': id,
    'Description': description,
    'UTCStartTime': startUtc.toUtc().toIso8601String(),
    'UTCEndTime': endUtc.toUtc().toIso8601String(),
    'BookingStatus': bookingStatus.raw.isEmpty ? null : bookingStatus.raw,
    'LocationID': locationId,
    'LocationName': locationName,
    'Location': room,
    'Activity': activity,
    'Group': group,
    'Trainer': trainer,
    'AdditionalInformation': additionalInformation,
    'LessonColor': color,
    'SpotsInt': participants,
    'MaximumParticipants': maximumParticipants,
    'MinimumParticipants': minimumParticipants,
    'Full': full,
    'LikedLesson': liked,
    'CanUseWaitingList': canUseWaitingList,
    'AmountAsString': amount,
    'Warning': warning,
    'ThirdPartyId': thirdPartyId,
    'LessonStartTime': gymStart == null ? null : _wallText(gymStart!),
    'LessonEndTime': gymEnd == null ? null : _wallText(gymEnd!),
  };

  Lesson copyWith({
    BookingStatus? bookingStatus,
    bool? liked,
    int? participants,
    DateTime? gymStart,
    DateTime? gymEnd,
  }) => Lesson(
    id: id,
    description: description,
    startUtc: startUtc,
    endUtc: endUtc,
    bookingStatus: bookingStatus ?? this.bookingStatus,
    locationId: locationId,
    locationName: locationName,
    room: room,
    activity: activity,
    group: group,
    trainer: trainer,
    additionalInformation: additionalInformation,
    color: color,
    participants: participants ?? this.participants,
    maximumParticipants: maximumParticipants,
    minimumParticipants: minimumParticipants,
    full: full,
    liked: liked ?? this.liked,
    canUseWaitingList: canUseWaitingList,
    amount: amount,
    warning: warning,
    thirdPartyId: thirdPartyId,
    gymStart: gymStart ?? this.gymStart,
    gymEnd: gymEnd ?? this.gymEnd,
  );
}

/// The API gives the status as free text and the spec does not list the values. The raw
/// value is therefore kept; the derivations below are the only place that interprets it.
///
/// Seen in real data (probe, 22-09-2026): `Gereserveerd` (booked, future lessons),
/// `Reservering_vast` (a fixed reservation, also booked), `Aangemeld` (only on lessons that
/// are over: attended) and no status at all on lessons you are not in. A waiting-list value
/// has not been seen yet, so that one is still recognised by keyword.
///
/// Deliberately wrapped around a non-nullable String: at runtime an extension type *is* its
/// representation, so `BookingStatus(null)` would simply be `null` and drop out of a `??`.
extension type const BookingStatus(String raw) {
  String get _norm => raw.toLowerCase();

  bool get isWaitingList => _norm.contains('wait') || _norm.contains('wacht');

  /// Took part: the status a booking gets once the lesson is over.
  bool get isAttended => _norm == 'aangemeld' || _norm == 'attended';

  bool get isBooked =>
      isAttended ||
      !isWaitingList &&
          !_norm.contains('not') &&
          !_norm.contains('niet') &&
          (_norm.contains('book') ||
              _norm.contains('geboekt') ||
              _norm.contains('reserv') ||
              _norm.contains('joined'));

  /// Booked or on the waiting list: everything for which cancelling makes sense.
  bool get isMine => isBooked || isWaitingList;
}

/// A lesson as several accounts see it at once: the lesson itself is the same for everyone
/// at the location, who is in it is not.
class SharedLesson {
  const SharedLesson({required this.lesson, required this.locationId, this.bookings = const {}});

  final Lesson lesson;

  /// Lesson ids are the gym's own: two gyms may well use the same number.
  final int locationId;

  /// The accounts (by id) that are booked, on the waiting list, or took part.
  final Map<String, BookingStatus> bookings;

  /// One status to show for the lot: booked if anyone is, else the waiting list.
  BookingStatus get status {
    BookingStatus? waiting;
    for (final status in bookings.values) {
      if (status.isBooked) return status;
      if (status.isWaitingList) waiting ??= status;
    }
    return waiting ?? const BookingStatus('');
  }

  /// The lesson carrying [status], for whatever draws a single lesson.
  Lesson get shown => lesson.copyWith(bookingStatus: status);

  bool get isMine => bookings.values.any((s) => s.isMine);
}
