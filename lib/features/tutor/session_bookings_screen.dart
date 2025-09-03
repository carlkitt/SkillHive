import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/available_slot.dart';
import '../../services/session_service.dart';

class SessionBookingsScreen extends StatefulWidget {
  final int tutorId;
  final int sessionId;
  final String? jwtToken; // optional, will fallback to SharedPreferences

  const SessionBookingsScreen({
    Key? key,
    required this.tutorId,
    required this.sessionId,
    this.jwtToken,
  }) : super(key: key);

  @override
  _SessionBookingsScreenState createState() => _SessionBookingsScreenState();
}

class _SessionBookingsScreenState extends State<SessionBookingsScreen> {
  late Future<List<AvailableSlot>> _futureSlots;

  @override
  void initState() {
    super.initState();
    _futureSlots = _loadSlots();
  }

  Future<String?> _getToken() async {
    if (widget.jwtToken != null) return widget.jwtToken;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  Future<List<AvailableSlot>> _loadSlots() async {
    final token = await _getToken();
    if (token == null) throw Exception('Missing auth token');
    final svc = SessionService();
    return await svc.fetchSessionBookings(
      widget.tutorId,
      widget.sessionId,
      token,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Session Bookings')),
      body: FutureBuilder<List<AvailableSlot>>(
        future: _futureSlots,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }
          final slots = snap.data ?? [];
          if (slots.isEmpty)
            return const Center(child: Text('No bookings yet'));
          return ListView.builder(
            itemCount: slots.length,
            itemBuilder: (context, idx) {
              final slot = slots[idx];
              final start = slot.slotStart;
              final timeLabel = _formatSlotLabel(start, slot.slotEnd);
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 6.0,
                ),
                child: Card(
                  child: ExpansionTile(
                    initiallyExpanded: true,
                    title: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            timeLabel,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Chip(label: Text('${slot.students.length}')),
                      ],
                    ),
                    children:
                        slot.students.map((s) => _buildStudentRow(s)).toList(),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatSlotLabel(DateTime start, DateTime? end) {
    final startStr = _formatTime(start);
    final endStr = end != null ? _formatTime(end) : '';
    return endStr.isNotEmpty ? '$startStr - $endStr' : startStr;
  }

  String _formatTime(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildStudentRow(StudentBooking s) {
    // convert from generated model: StudentBooking is declared in available_slot.dart
    return ListTile(
      leading: CircleAvatar(
        backgroundImage:
            s.profilePicUrl != null && s.profilePicUrl!.isNotEmpty
                ? NetworkImage(s.profilePicUrl!) as ImageProvider
                : const AssetImage('assets/images/category.png'),
      ),
      title: Text(s.studentName.isNotEmpty ? s.studentName : s.studentUserId),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (s.voucherCode != null)
            Text(
              'Voucher: ${s.voucherCode} (discount ${s.voucherDiscount ?? ''})',
            ),
          Text(
            'Price: ${s.priceAfter != null ? s.priceAfter!.toStringAsFixed(2) : 'N/A'}',
          ),
        ],
      ),
      trailing:
          s.voucherCode != null
              ? const Icon(Icons.card_giftcard, color: Colors.green)
              : null,
      onTap: () {
        // optional: open booking details
      },
    );
  }
}
