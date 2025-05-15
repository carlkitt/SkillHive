class AvailableTime {
  final String day;
  final String time;
  final int booked;
  final int capacity;
  final bool ongoing;

  AvailableTime({
    required this.day,
    required this.time,
    required this.booked,
    required this.capacity,
    required this.ongoing,
  });
}
