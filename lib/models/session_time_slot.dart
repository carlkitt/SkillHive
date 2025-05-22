class SessionTimeSlot {
  final String label;
  final int booked;
  final int total;
  final bool ongoing;

  SessionTimeSlot({
    required this.label,
    required this.booked,
    required this.total,
    required this.ongoing,
  });
}
