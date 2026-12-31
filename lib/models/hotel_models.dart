double _money(dynamic v) => (v as num?)?.toDouble() ?? 0;
int _count(dynamic v) => (v as num?)?.toInt() ?? 0;
String _text(dynamic v) => v as String? ?? '';
List<T> _list<T>(dynamic v, T Function(Map<String, dynamic>) read) =>
    (v as List<dynamic>? ?? const []).map((e) => read(e as Map<String, dynamic>)).toList();

/// The days and guests somebody searched for. Days are written yyyy-MM-dd, as at the hotel.
class HotelStay {
  final String checkIn;
  final String checkOut;
  final int adults;
  final int children;

  const HotelStay({
    required this.checkIn,
    required this.checkOut,
    this.adults = 2,
    this.children = 0,
  });

  HotelStay copyWith({String? checkIn, String? checkOut, int? adults, int? children}) => HotelStay(
        checkIn: checkIn ?? this.checkIn,
        checkOut: checkOut ?? this.checkOut,
        adults: adults ?? this.adults,
        children: children ?? this.children,
      );

  Map<String, String> toQuery() => {
        'check_in': checkIn,
        'check_out': checkOut,
        'adults': '$adults',
        'children': '$children',
      };

  factory HotelStay.fromQuery(Map<String, String> q) => HotelStay(
        checkIn: q['check_in'] ?? '',
        checkOut: q['check_out'] ?? '',
        adults: int.tryParse(q['adults'] ?? '') ?? 2,
        children: int.tryParse(q['children'] ?? '') ?? 0,
      );
}

class HotelRoomType {
  final int id;
  final String name;
  final String? nameEn;
  final String description;
  final double basePrice;
  final int maxAdults;
  final int maxChildren;
  final int sizeSqm;
  final String bedType;
  final String? photoUrl;
  final List<String> amenities;

  const HotelRoomType({
    required this.id,
    required this.name,
    this.nameEn,
    this.description = '',
    this.basePrice = 0,
    this.maxAdults = 0,
    this.maxChildren = 0,
    this.sizeSqm = 0,
    this.bedType = '',
    this.photoUrl,
    this.amenities = const [],
  });

  factory HotelRoomType.fromJson(Map<String, dynamic> json) => HotelRoomType(
        id: _count(json['id']),
        name: _text(json['name']),
        nameEn: json['name_en'] as String?,
        description: _text(json['description']),
        basePrice: _money(json['base_price']),
        maxAdults: _count(json['max_adults']),
        maxChildren: _count(json['max_children']),
        sizeSqm: _count(json['size_sqm']),
        bedType: _text(json['bed_type']),
        photoUrl: json['photo_url'] as String?,
        amenities: (json['amenities'] as List<dynamic>? ?? const []).cast<String>(),
      );
}

class HotelTerms {
  final double depositPercent;
  final int holdHours;
  final int freeCancelDays;
  final double lateCancelFeePercent;
  final double noShowFeePercent;

  const HotelTerms({
    this.depositPercent = 0,
    this.holdHours = 0,
    this.freeCancelDays = 0,
    this.lateCancelFeePercent = 0,
    this.noShowFeePercent = 0,
  });

  factory HotelTerms.fromJson(Map<String, dynamic> json) => HotelTerms(
        depositPercent: _money(json['deposit_percent']),
        holdHours: _count(json['hold_hours']),
        freeCancelDays: _count(json['free_cancel_days']),
        lateCancelFeePercent: _money(json['late_cancel_fee_percent']),
        noShowFeePercent: _money(json['no_show_fee_percent']),
      );
}

class HotelInfo {
  final String name;
  final String address;
  final String phone;
  final double latitude;
  final double longitude;
  final String checkInTime;
  final String checkOutTime;
  final HotelTerms terms;
  final List<HotelRoomType> roomTypes;

  const HotelInfo({
    required this.name,
    this.address = '',
    this.phone = '',
    this.latitude = 0,
    this.longitude = 0,
    this.checkInTime = '',
    this.checkOutTime = '',
    this.terms = const HotelTerms(),
    this.roomTypes = const [],
  });

  factory HotelInfo.fromJson(Map<String, dynamic> json) {
    final hotel = json['hotel'] as Map<String, dynamic>;
    return HotelInfo(
      name: _text(hotel['name']),
      address: _text(hotel['address']),
      phone: _text(hotel['phone']),
      latitude: _money(hotel['latitude']),
      longitude: _money(hotel['longitude']),
      checkInTime: _text(hotel['check_in_time']),
      checkOutTime: _text(hotel['check_out_time']),
      terms: HotelTerms.fromJson(json['terms'] as Map<String, dynamic>),
      roomTypes: _list(json['room_types'], HotelRoomType.fromJson),
    );
  }
}

/// A room type that is free for a stay, with what the whole stay costs.
class HotelOffer {
  final HotelRoomType roomType;
  final int nights;
  final int availableRooms;
  final double totalAmount;
  final double depositAmount;

  const HotelOffer({
    required this.roomType,
    required this.nights,
    required this.availableRooms,
    required this.totalAmount,
    required this.depositAmount,
  });

  factory HotelOffer.fromJson(Map<String, dynamic> json) => HotelOffer(
        roomType: HotelRoomType.fromJson(json['room_type'] as Map<String, dynamic>),
        nights: _count(json['nights']),
        availableRooms: _count(json['available_rooms']),
        totalAmount: _money(json['total_amount']),
        depositAmount: _money(json['deposit_amount']),
      );
}

/// A slip the guest sent (PENDING, COMPLETED, FAILED, REFUNDED) or a refund (PENDING, COMPLETED, REJECTED).
class HotelMoneyMove {
  final double amount;
  final String status;
  final String? sentAt;

  const HotelMoneyMove({required this.amount, required this.status, this.sentAt});

  factory HotelMoneyMove.fromJson(Map<String, dynamic> json) => HotelMoneyMove(
        amount: _money(json['amount']),
        status: _text(json['status']),
        sentAt: json['sent_at'] as String?,
      );
}

/// What the hotel knows about a booking.
class HotelReservation {
  final String confirmationCode;
  final String status;
  final String roomTypeName;
  final String? roomTypeNameEn;
  final int nights;
  final double totalAmount;
  final double paidAmount;
  final double refundedAmount;
  final double balanceDue;
  final double depositDue;
  final String? depositDueAt;
  final String? freeCancelUntil;
  final double lateCancelFeePercent;
  final bool cancellable;
  final String? closeReason;
  final List<HotelMoneyMove> payments;
  final List<HotelMoneyMove> refunds;

  const HotelReservation({
    required this.confirmationCode,
    required this.status,
    required this.roomTypeName,
    this.roomTypeNameEn,
    this.nights = 0,
    this.totalAmount = 0,
    this.paidAmount = 0,
    this.refundedAmount = 0,
    this.balanceDue = 0,
    this.depositDue = 0,
    this.depositDueAt,
    this.freeCancelUntil,
    this.lateCancelFeePercent = 0,
    this.cancellable = false,
    this.closeReason,
    this.payments = const [],
    this.refunds = const [],
  });

  bool get isDepositDue => depositDue > 0;

  /// The deposit while one is due, then the rest.
  double get amountDue => isDepositDue ? depositDue : balanceDue;
  bool get hasPendingSlip => payments.any((p) => p.status == 'PENDING');
  bool get isClosed => status == 'CANCELLED' || status == 'NO_SHOW';
  bool get canPay =>
      const ['PENDING', 'CONFIRMED', 'CHECKED_IN'].contains(status) && amountDue > 0;

  factory HotelReservation.fromJson(Map<String, dynamic> json) => HotelReservation(
        confirmationCode: _text(json['confirmation_code']),
        status: _text(json['status']),
        roomTypeName: _text(json['room_type_name']),
        roomTypeNameEn: json['room_type_name_en'] as String?,
        nights: _count(json['nights']),
        totalAmount: _money(json['total_amount']),
        paidAmount: _money(json['paid_amount']),
        refundedAmount: _money(json['refunded_amount']),
        balanceDue: _money(json['balance_due']),
        depositDue: _money(json['deposit_due']),
        depositDueAt: json['deposit_due_at'] as String?,
        freeCancelUntil: json['free_cancel_until'] as String?,
        lateCancelFeePercent: _money(json['late_cancel_fee_percent']),
        cancellable: json['cancellable'] as bool? ?? false,
        closeReason: json['close_reason'] as String?,
        payments: _list(json['payments'], HotelMoneyMove.fromJson),
        refunds: _list(json['refunds'], HotelMoneyMove.fromJson),
      );
}

class HotelBooking {
  final String id;

  /// SENDING until the hotel answers, FAILED when it never received the booking, then the hotel's own status.
  final String status;
  final String checkInDate;
  final String checkOutDate;
  final HotelReservation? reservation;

  const HotelBooking({
    required this.id,
    required this.status,
    required this.checkInDate,
    required this.checkOutDate,
    this.reservation,
  });

  /// The guest is waiting for the hotel to do something.
  bool get isWaiting => status == 'SENDING' || (reservation?.hasPendingSlip ?? false);

  factory HotelBooking.fromJson(Map<String, dynamic> json) => HotelBooking(
        id: _text(json['id']),
        status: _text(json['status']),
        checkInDate: _text(json['check_in_date']),
        checkOutDate: _text(json['check_out_date']),
        reservation: json['reservation'] == null
            ? null
            : HotelReservation.fromJson(json['reservation'] as Map<String, dynamic>),
      );
}

class HotelPromptPayQr {
  final String promptPayId;
  final String merchantName;
  final double amount;
  final String payload;

  const HotelPromptPayQr({
    required this.promptPayId,
    required this.merchantName,
    required this.amount,
    required this.payload,
  });

  factory HotelPromptPayQr.fromJson(Map<String, dynamic> json) => HotelPromptPayQr(
        promptPayId: _text(json['prompt_pay_id']),
        merchantName: _text(json['merchant_name']),
        amount: _money(json['amount']),
        payload: _text(json['payload']),
      );
}

class HotelCancellationQuote {
  final bool cancellable;
  final double fee;
  final double refund;
  final int pendingSlips;

  const HotelCancellationQuote({
    required this.cancellable,
    this.fee = 0,
    this.refund = 0,
    this.pendingSlips = 0,
  });

  factory HotelCancellationQuote.fromJson(Map<String, dynamic> json) => HotelCancellationQuote(
        cancellable: json['cancellable'] as bool? ?? false,
        fee: _money(json['fee']),
        refund: _money(json['refund']),
        pendingSlips: _count(json['pending_slips']),
      );
}
