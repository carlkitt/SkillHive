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
              // Top row: time on left, prominent topic title + icon on right
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "${slot.day}, ${slot.time}",
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  if (slot.topicTitle.isNotEmpty)
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Subtle pill background to highlight the topic
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber[50],
                              borderRadius: BorderRadius.circular(6),
                            ),
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.35,
                            ),
                            child: Text(
                              slot.topicTitle,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.black87,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            icon: Icon(
                              Icons.lightbulb_outline,
                              color: Colors.amber[800],
                              size: 20,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            onPressed: null,
                            tooltip: 'Topic',
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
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
              // session id is intentionally not shown in the production UI
              // (it was previously used for debugging/linking)
            ],
          ),
        ),
      ),
    );
  }
}
