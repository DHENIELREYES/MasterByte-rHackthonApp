// lib/models/time_slot.dart

class TimeSlot {
  final String day;
  final String startTime;
  final String endTime;

  const TimeSlot({
    required this.day,
    required this.startTime,
    required this.endTime,
  });

  /// Human-readable label, e.g. "Mon 07:30–09:00"
  String get display => '$day $startTime–$endTime';

  Map<String, dynamic> toMap() => {
    'day': day,
    'startTime': startTime,
    'endTime': endTime,
  };

  static TimeSlot fromMap(Map<String, dynamic> m) => TimeSlot(
    day: m['day'] as String? ?? '',
    startTime: m['startTime'] as String? ?? '',
    endTime: m['endTime'] as String? ?? '',
  );
}