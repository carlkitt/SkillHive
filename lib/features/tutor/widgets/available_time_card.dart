import 'package:flutter/material.dart';
import '../../../models/available_time.dart';

class AvailableTimeCard extends StatelessWidget {
  final AvailableTime slot;
  final VoidCallback onTap;

  const AvailableTimeCard({Key? key, required this.slot, required this.onTap})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: slot.ongoing ? Colors.orange[100] : Colors.white,
          border: Border.all(
            color: slot.ongoing ? Colors.orange : Colors.grey[300]!,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${slot.day} - ${slot.time}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: slot.ongoing ? Colors.orange : Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${slot.booked}/${slot.capacity} booked',
              style: TextStyle(
                fontSize: 12,
                color: slot.ongoing ? Colors.orange : Colors.black54,
              ),
            ),
            if (slot.ongoing)
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Text(
                  'Ongoing',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            // optional small session id hint for linking
            if (slot.sessionId != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'session: ${slot.sessionId}',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
