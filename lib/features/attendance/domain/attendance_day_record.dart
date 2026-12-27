import 'package:collection/collection.dart';
import '../../../core/constants/enums.dart';
import 'attendance_event.dart';

class AttendanceDayRecord {
  final DateTime date; // normalized to yyyy-mm-dd
  final List<AttendanceEvent> events;

  const AttendanceDayRecord({required this.date, required this.events});

  List<AttendanceEvent> get sortedEvents {
    final list = [...events]..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return list;
  }

  AttendanceEvent? get checkIn =>
      sortedEvents.where((e) => e.type == AttendanceEventType.checkIn).firstOrNull;
  AttendanceEvent? get checkOut =>
      sortedEvents.where((e) => e.type == AttendanceEventType.checkOut).lastOrNull;

  List<OutSession> get outSessions {
    final sessions = <OutSession>[];
    DateTime? openOut;
    for (final e in sortedEvents) {
      if (e.type == AttendanceEventType.out) {
        openOut = e.timestamp;
      } else if (e.type == AttendanceEventType.inEvent && openOut != null) {
        sessions.add(OutSession(outAt: openOut, inAt: e.timestamp));
        openOut = null;
      }
    }
    if (openOut != null) {
      sessions.add(OutSession(outAt: openOut));
    }
    return sessions;
  }

  Duration get totalOutDuration {
    var total = Duration.zero;
    for (final s in outSessions) {
      total += s.duration;
    }
    return total;
  }

  Duration? get currentOutDuration {
    final open = outSessions.where((s) => s.isOpen).firstOrNull;
    if (open == null) return null;
    return DateTime.now().difference(open.outAt);
  }

  Duration get totalWorkingDuration {
    final inEvent = checkIn;
    final outEvent = checkOut;
    if (inEvent == null) return Duration.zero;
    final end = outEvent?.timestamp ?? DateTime.now();
    final gross = end.difference(inEvent.timestamp);
    final net = gross - totalOutDuration;
    return net.isNegative ? Duration.zero : net;
  }

  AttendanceStatus get status {
    if (events.isEmpty) return AttendanceStatus.notCheckedIn;
    final last = sortedEvents.last.type;
    switch (last) {
      case AttendanceEventType.checkIn:
        return AttendanceStatus.working;
      case AttendanceEventType.out:
        return AttendanceStatus.out;
      case AttendanceEventType.inEvent:
        return AttendanceStatus.working;
      case AttendanceEventType.checkOut:
        return AttendanceStatus.checkedOut;
    }
  }

  bool get hasOpenOut => outSessions.any((s) => s.isOpen);

  bool get hasMissingCheckout =>
      checkIn != null && checkOut == null && !hasOpenOut && status != AttendanceStatus.checkedOut;

  int get lateMinutes {
    // Calculated against config in service layer; keep zero here as placeholder.
    return 0;
  }

  Map<String, dynamic> toJson() => {
        'date': DateTime(date.year, date.month, date.day).toIso8601String(),
        'events': events.map((e) => e.toJson()).toList(),
      };

  factory AttendanceDayRecord.fromJson(Map<String, dynamic> json) => AttendanceDayRecord(
        date: DateTime.parse(json['date'] as String),
        events: (json['events'] as List<dynamic>? ?? [])
            .map((e) => AttendanceEvent.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
      );

  static AttendanceDayRecord empty(DateTime date) => AttendanceDayRecord(
        date: DateTime(date.year, date.month, date.day),
        events: const [],
      );
}

