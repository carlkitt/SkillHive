import '../models/session_time_slot.dart';

final List<SessionTimeSlot> mockTimeSlots = [
  SessionTimeSlot(
    label: 'Tue, 09:00 AM - 10:00 AM',
    booked: 4,
    total: 4,
    ongoing: true,
  ),
  SessionTimeSlot(
    label: 'Fri, 6:00 PM - 7:00 PM',
    booked: 1,
    total: 4,
    ongoing: false,
  ),
  SessionTimeSlot(
    label: 'Thur, 9:00 AM - 10:00 AM',
    booked: 0,
    total: 4,
    ongoing: false,
  ),
];
