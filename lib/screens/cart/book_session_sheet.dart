import 'package:flutter/material.dart';
import '../../models/session_time_slot.dart';
import '../../data/mock_time_slots.dart';
import '../../models/voucher.dart';
import '../../data/mock_vouchers.dart';

Future<void> showBookSessionSheet(
  BuildContext context,
  Map<String, dynamic> session, {
  List<SessionTimeSlot>? times,
}) {
  final List<SessionTimeSlot> timeSlots = times ?? mockTimeSlots;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (context) {
      return _BookSessionSheetContent(session: session, timeSlots: timeSlots);
    },
  );
}

class _BookSessionSheetContent extends StatefulWidget {
  final Map<String, dynamic> session;
  final List<SessionTimeSlot> timeSlots;

  const _BookSessionSheetContent({
    Key? key,
    required this.session,
    required this.timeSlots,
  }) : super(key: key);

  @override
  State<_BookSessionSheetContent> createState() =>
      _BookSessionSheetContentState();
}

class _BookSessionSheetContentState extends State<_BookSessionSheetContent> {
  int? selectedIndex;
  Voucher? selectedVoucher;

  final List<Voucher> studentVouchers = mockVouchers;

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final timeSlots = widget.timeSlots;

    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black, width: 2),
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.white,
                ),
                child:
                    session['image'] != null
                        ? ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.network(
                            session['image'],
                            fit: BoxFit.cover,
                          ),
                        )
                        : Icon(Icons.image, size: 40, color: Colors.grey),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session['sessionName'],
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2),
                    Text(
                      session['tutorName'],
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2),
                    Text(
                      '₱${session['price']}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Divider(thickness: 1),
          SizedBox(height: 4),
          Text(
            'Available Time',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          SizedBox(height: 8),
          ...List.generate(timeSlots.length, (i) {
            final slot = timeSlots[i];
            final isSelected = selectedIndex == i;
            final isOngoing = slot.ongoing;
            return GestureDetector(
              onTap:
                  isOngoing
                      ? null
                      : () {
                        setState(() {
                          selectedIndex = i;
                        });
                      },
              child: _timeSlotTile(slot, isSelected, isOngoing),
            );
          }),
          SizedBox(height: 18),
          Divider(thickness: 1),
          SizedBox(height: 8),
          // Voucher selection button
          if (studentVouchers.isNotEmpty)
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<Voucher>(
                    value: selectedVoucher,
                    hint: Text('Use a voucher'),
                    items:
                        studentVouchers
                            .map(
                              (v) => DropdownMenuItem(
                                value: v,
                                child: Text(v.displayName),
                              ),
                            )
                            .toList(),
                    onChanged: (val) {
                      setState(() {
                        selectedVoucher = val;
                      });
                    },
                    isExpanded: true,
                    decoration: InputDecoration(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                if (selectedVoucher != null)
                  IconButton(
                    icon: Icon(Icons.clear),
                    onPressed: () {
                      setState(() {
                        selectedVoucher = null;
                      });
                    },
                  ),
              ],
            ),
          if (studentVouchers.isNotEmpty) SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                padding: EdgeInsets.symmetric(vertical: 10),
              ),
              onPressed:
                  selectedIndex != null
                      ? () {
                        Navigator.of(context).pop();
                        // Add booking logic here if needed
                        // selectedVoucher contains the voucher used, if any
                      }
                      : null,
              child: Text(
                'Book',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _timeSlotTile(SessionTimeSlot slot, bool isSelected, bool isOngoing) {
  return Opacity(
    opacity: isOngoing ? 0.5 : 1.0,
    child: Container(
      margin: EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color:
            isSelected
                ? Colors.amber[100]
                : isOngoing
                ? Colors.grey[200]
                : Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color:
              isSelected
                  ? Colors.amber
                  : isOngoing
                  ? Colors.amber
                  : Colors.grey[300]!,
          width: isSelected ? 2 : (isOngoing ? 1.5 : 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slot.label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      'Booked: ${slot.booked}/${slot.total}',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    if (isOngoing)
                      Padding(
                        padding: const EdgeInsets.only(left: 8.0),
                        child: Text(
                          '(Ongoing)',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
