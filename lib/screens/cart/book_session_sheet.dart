import 'package:flutter/material.dart';
import 'dart:io';
import '../../models/available_time.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:skillhive/services/booking_service.dart';
import '../../providers/cart_provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../models/voucher.dart';

Future<void> showBookSessionSheet(
  BuildContext context,
  Map<String, dynamic> session, {
  List<AvailableTime>? times,

  /// Optional async callback invoked when the user confirms a slot.
  /// The callback receives a Map describing the chosen slot and session.
  Future<void> Function(Map<String, dynamic> booking)? onConfirm,

  /// Label for the confirm button. Defaults to 'Book'.
  String confirmLabel = 'Catch',

  /// When false, the voucher selection dropdown will be hidden and user vouchers won't be loaded
  bool allowVoucher = true,
}) {
  final List<AvailableTime>? timeSlots = times;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (context) {
      return _BookSessionSheetContent(
        session: session,
        timeSlots: timeSlots,
        onConfirm: onConfirm,
        confirmLabel: confirmLabel,
        allowVoucher: allowVoucher,
      );
    },
  );
}

class _BookSessionSheetContent extends StatefulWidget {
  final Map<String, dynamic> session;
  final List<AvailableTime>? timeSlots;
  final Future<void> Function(Map<String, dynamic> booking)? onConfirm;
  final String confirmLabel;
  final bool allowVoucher;

  const _BookSessionSheetContent({
    Key? key,
    required this.session,
    this.timeSlots,
    this.onConfirm,
    this.confirmLabel = 'Book',
    this.allowVoucher = true,
  }) : super(key: key);

  @override
  State<_BookSessionSheetContent> createState() =>
      _BookSessionSheetContentState();
}

class _BookSessionSheetContentState extends State<_BookSessionSheetContent> {
  int? selectedIndex;
  Voucher? selectedVoucher;

  List<Voucher> studentVouchers = [];

  List<AvailableTime> _timeSlotsLocal = [];
  bool _loadingTimes = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    if (widget.timeSlots != null && widget.timeSlots!.isNotEmpty) {
      _timeSlotsLocal = widget.timeSlots!;
    } else {
      _loadAvailableTimes();
    }
    // load user vouchers from inventory only when vouchers are allowed
    if (widget.allowVoucher) {
      _loadUserVouchers();
    }
  }

  Future<void> _loadUserVouchers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      if (userId == null) return;
      final apiBase =
          dotenv.env['API_BASE_URL'] ?? 'http://192.168.31.188:3000';
      final uri = Uri.parse('$apiBase/api/inventory/$userId');
      final resp = await http.get(uri).timeout(const Duration(seconds: 5));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final vouchersData = List.from(data['vouchers'] ?? []);
        studentVouchers =
            vouchersData
                .map(
                  (v) => Voucher(
                    id:
                        (v['inventory_id'] ?? v['item_id'] ?? v['id'])
                            .toString(),
                    displayName: v['name']?.toString() ?? 'Voucher',
                  ),
                )
                .toList();
        setState(() {});
      }
    } catch (e) {
      // ignore errors; leave vouchers empty
    }
  }

  Future<void> _loadAvailableTimes() async {
    setState(() {
      _loadingTimes = true;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      // Use env API_BASE_URL if set; fallback to local machine IP so Android devices/emulators can reach the host
      final apiBase =
          dotenv.env['API_BASE_URL'] ?? 'http://192.168.31.188:3000';
      // include the /api prefix to match server routing
      // include session_id to fetch only times for the session
      final sid =
          widget.session['session_id'] ??
          widget.session['id'] ??
          widget.session['sessionId'];
      final uri = Uri.parse(
        '$apiBase/api/available-times${sid != null ? '?session_id=$sid' : ''}',
      );
      final resp = await http
          .get(
            uri,
            headers: {if (token != null) 'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 5));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as List;
        _timeSlotsLocal =
            data
                .map((m) => AvailableTime.fromMap(Map<String, dynamic>.from(m)))
                .toList();
        _loadError = null;
      } else {
        _timeSlotsLocal = [];
        _loadError = 'Server returned ${resp.statusCode}';
      }
    } catch (e) {
      _timeSlotsLocal = [];
      _loadError = e.toString();
    }
    setState(() {
      _loadingTimes = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final timeSlots = _timeSlotsLocal;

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
                          child: Builder(
                            builder: (ctx) {
                              final img = session['image'].toString();
                              if (img.startsWith('file://')) {
                                try {
                                  final path = Uri.parse(img).toFilePath();
                                  return Image.file(
                                    File(path),
                                    fit: BoxFit.cover,
                                  );
                                } catch (_) {}
                              }
                              try {
                                if (img.startsWith('/') ||
                                    img.contains(':\\')) {
                                  final f = File(img);
                                  if (f.existsSync())
                                    return Image.file(f, fit: BoxFit.cover);
                                }
                              } catch (_) {}
                              return Image.network(img, fit: BoxFit.cover);
                            },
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
          if (_loadingTimes)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(12.0),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_loadError != null && timeSlots.isEmpty)
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Text(
                'Failed to load available times: $_loadError',
                style: TextStyle(color: Colors.red),
              ),
            )
          else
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
                child: _timeSlotTile(context, slot, isSelected, isOngoing),
              );
            }),
          SizedBox(height: 18),
          Divider(thickness: 1),
          SizedBox(height: 8),
          // Voucher selection button (only when allowed)
          if (widget.allowVoucher && studentVouchers.isNotEmpty)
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
          if (widget.allowVoucher && studentVouchers.isNotEmpty)
            SizedBox(height: 12),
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
                      ? () async {
                        final chosen = _timeSlotsLocal[selectedIndex!];
                        final payload = {
                          'session': session,
                          'slot': {
                            'id': chosen.id,
                            'day': chosen.day,
                            'time': chosen.time,
                            'sessionId': chosen.sessionId,
                          },
                        };
                        // close sheet first
                        Navigator.of(context).pop();
                        if (widget.onConfirm != null) {
                          await widget.onConfirm!(payload);
                        } else {
                          // Default behavior when no onConfirm provided:
                          // Try immediate booking, fall back to add-to-cart.
                          Navigator.of(context).pop();
                          try {
                            final availId = chosen.id ?? 0;
                            if (availId > 0) {
                              debugPrint(
                                'BOOKING: attempting immediate book available_time_id=$availId voucher=${selectedVoucher?.id}',
                              );
                              final resp =
                                  await BookingService.bookAvailableTime(
                                    availId,
                                    voucherInventoryId:
                                        selectedVoucher != null
                                            ? int.tryParse(selectedVoucher!.id)
                                            : null,
                                  );
                              debugPrint('BOOKING: server response=$resp');

                              // If the booking endpoint returned a booking id, try to set its status to 'pending'
                              try {
                                int? bookingId;
                                try {
                                  final idVal = (resp['id'] ?? resp['booking_id'] ?? resp['bookingId']);
                                  if (idVal is int) bookingId = idVal;
                                  else bookingId = int.tryParse(idVal?.toString() ?? '');
                                } catch (_) {
                                  bookingId = null;
                                }
                                if (bookingId != null && bookingId > 0) {
                                  final updated = await BookingService.updateBookingStatus(bookingId, 'pending');
                                  if (!updated) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Booking created but failed to set pending status')),
                                    );
                                  }
                                }
                              } catch (_) {}

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Booking successful'),
                                ),
                              );
                              return;
                            }
                            throw Exception('Invalid available id');
                          } catch (e) {
                            debugPrint(
                              'BOOKING: immediate booking failed: $e — falling back to add-to-cart',
                            );
                            // add to cart
                            final provider = Provider.of<CartProvider>(
                              context,
                              listen: false,
                            );
                            final sessionMap = Map<String, dynamic>.from(
                              session,
                            );
                            sessionMap['chosen_slot'] = {
                              'id': chosen.id,
                              'day': chosen.day,
                              'time': chosen.time,
                              'sessionId': chosen.sessionId,
                            };
                            await provider.add(sessionMap);
                            Navigator.pushNamed(context, '/hivecart');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Booking failed: ${e.toString()} — item added to cart',
                                ),
                              ),
                            );
                          }
                        }
                      }
                      : null,
              child: Text(
                widget.confirmLabel,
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

Widget _timeSlotTile(
  BuildContext context,
  AvailableTime slot,
  bool isSelected,
  bool isOngoing,
) {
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
                  '${slot.day}, ${slot.time}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 6),
                // show topic title pill + icon when available
                if (slot.topicTitle.isNotEmpty ||
                    slot.topicDescription.isNotEmpty)
                  Row(
                    children: [
                      if (slot.topicTitle.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber[50],
                            borderRadius: BorderRadius.circular(6),
                          ),
                          constraints: BoxConstraints(maxWidth: 200),
                          child: Text(
                            slot.topicTitle,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      IconButton(
                        icon: Icon(
                          Icons.lightbulb_outline,
                          size: 18,
                          color: Colors.amber[800],
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        onPressed: () {
                          // show dialog with description using the provided BuildContext
                          showDialog<void>(
                            context: context,
                            builder:
                                (ctx) => AlertDialog(
                                  title: Text(
                                    slot.topicTitle.isNotEmpty
                                        ? slot.topicTitle
                                        : 'Topic',
                                  ),
                                  content: SingleChildScrollView(
                                    child: Text(
                                      slot.topicDescription.isNotEmpty
                                          ? slot.topicDescription
                                          : 'No description provided.',
                                    ),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.of(ctx).pop(),
                                      child: const Text('Close'),
                                    ),
                                  ],
                                ),
                          );
                        },
                        tooltip: 'Topic',
                      ),
                    ],
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'Booked: ${slot.booked}/${slot.capacity}',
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

// Helper to get a BuildContext for dialogs when needed inside pure functions.
BuildContext navigatorKeyOverlayContext() {
  // fallback to WidgetsBinding overlay context
  final ctx = WidgetsBinding.instance.focusManager.primaryFocus?.context;
  if (ctx != null) return ctx;
  throw Exception('No valid BuildContext available to show dialog');
}
