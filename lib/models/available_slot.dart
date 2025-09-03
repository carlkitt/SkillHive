class AvailableSlot {
  final int availableTimeId;
  final DateTime slotStart;
  final DateTime slotEnd;
  final List<StudentBooking> students;

  AvailableSlot({
    required this.availableTimeId,
    required this.slotStart,
    required this.slotEnd,
    required this.students,
  });

  factory AvailableSlot.fromJson(Map<String, dynamic> json) {
    return AvailableSlot(
      availableTimeId: json['available_time_id'],
      slotStart: DateTime.parse(json['slot_start']),
      slotEnd: DateTime.parse(json['slot_end']),
      students:
          (json['students'] as List)
              .map((s) => StudentBooking.fromJson(s))
              .toList(),
    );
  }
}

class StudentBooking {
  final int bookingId;
  final String studentUserId;
  final String studentName;
  final String? profilePicUrl;
  final int? voucherInventoryId;
  final int? voucherItemId;
  final String? voucherCode;
  final double? voucherDiscount;
  final DateTime? voucherUsedAt;
  final double? priceBefore;
  final double? priceAfter;
  final DateTime? bookedAt;

  StudentBooking({
    required this.bookingId,
    required this.studentUserId,
    required this.studentName,
    this.profilePicUrl,
    this.voucherInventoryId,
    this.voucherItemId,
    this.voucherCode,
    this.voucherDiscount,
    this.voucherUsedAt,
    this.priceBefore,
    this.priceAfter,
    this.bookedAt,
  });

  factory StudentBooking.fromJson(Map<String, dynamic> json) {
    return StudentBooking(
      bookingId: json['booking_id'],
      studentUserId: json['student_user_id'],
      studentName: json['student_name'] ?? '',
      profilePicUrl: json['profile_pic_url'],
      voucherInventoryId: json['voucher_inventory_id'],
      voucherItemId: json['voucher_item_id'],
      voucherCode: json['voucher_code'],
      voucherDiscount:
          (json['voucher_discount'] != null)
              ? double.tryParse(json['voucher_discount'].toString())
              : null,
      voucherUsedAt:
          json['voucher_used_at'] != null
              ? DateTime.tryParse(json['voucher_used_at'])
              : null,
      priceBefore:
          (json['price_before'] != null)
              ? double.tryParse(json['price_before'].toString())
              : null,
      priceAfter:
          (json['price_after'] != null)
              ? double.tryParse(json['price_after'].toString())
              : null,
      bookedAt:
          json['booked_at'] != null
              ? DateTime.tryParse(json['booked_at'])
              : null,
    );
  }
}
