class AvailableTime {
  final int? id;
  final int? sessionId;
  final String day;
  final String time;
  final String topicTitle;
  final String topicDescription;
  final int booked;
  final int capacity;
  final bool ongoing;

  AvailableTime({
    this.id,
    this.sessionId,
    required this.day,
    required this.time,
    this.topicTitle = '',
    this.topicDescription = '',
    required this.booked,
    required this.capacity,
    required this.ongoing,
  });

  factory AvailableTime.fromMap(Map<String, dynamic> m) => AvailableTime(
    id: m['id'] != null ? int.tryParse(m['id'].toString()) : null,
    sessionId:
        m['session_id'] != null
            ? int.tryParse(m['session_id'].toString())
            : null,
    day: m['day']?.toString() ?? '',
    time: m['time']?.toString() ?? '',
    booked: m['booked'] != null ? int.tryParse(m['booked'].toString()) ?? 0 : 0,
    capacity:
        m['capacity'] != null ? int.tryParse(m['capacity'].toString()) ?? 0 : 0,
    ongoing:
        (m['ongoing'] == 1 ||
            m['ongoing'] == true ||
            m['ongoing']?.toString() == '1'),
    topicTitle: (m['topic_title'] ?? m['title'] ?? m['topic'] ?? '').toString(),
    topicDescription:
        (m['topic_description'] ?? m['description'] ?? m['details'] ?? '')
            .toString(),
  );
}
