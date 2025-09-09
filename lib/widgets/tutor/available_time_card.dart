import 'package:flutter/material.dart';
import 'package:skillhive/models/available_time.dart';

class AvailableTimeCard extends StatelessWidget {
  final AvailableTime slot;
  final VoidCallback? onTap;

  const AvailableTimeCard({Key? key, required this.slot, this.onTap})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: slot.ongoing ? 0.5 : 1.0,
      child: GestureDetector(
        onTap: slot.ongoing ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: slot.ongoing ? Colors.grey : Colors.black26,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "${slot.day}, ${slot.time}",
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Text(
                    "Booked: ${slot.booked}/${slot.capacity}",
                    style: const TextStyle(fontSize: 12),
                  ),
                  if (slot.ongoing)
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Text(
                        "(Ongoing)",
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              // small session id hint for debugging/linking
              if (slot.sessionId != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'session: ${slot.sessionId}',
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
