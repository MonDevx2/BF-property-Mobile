import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/hotel_models.dart';

class HotelRepository {
  final ApiClient _client;

  HotelRepository(this._client);

  Future<T> _call<T>(Future<Response<dynamic>> request, T Function(dynamic data) read) async {
    try {
      return read((await request).data['data']);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  static HotelBooking _booking(dynamic data) => HotelBooking.fromJson(data as Map<String, dynamic>);

  /// False when this BF-property server is not connected to a hotel.
  Future<bool> isEnabled() => _call(
        _client.dio.get('/system/status'),
        (d) => (d as Map<String, dynamic>)['hotels_enabled'] as bool? ?? false,
      );

  Future<HotelInfo> getHotel() => _call(
        _client.dio.get('/hotels'),
        (d) => HotelInfo.fromJson(d as Map<String, dynamic>),
      );

  Future<List<HotelOffer>> search(HotelStay stay) => _call(
        _client.dio.get('/hotels/search', queryParameters: {
          'check_in': stay.checkIn,
          'check_out': stay.checkOut,
          'guests': stay.adults + stay.children,
        }),
        // The search counts guests together, but a child's bed does not take an adult
        (d) => (d as List<dynamic>)
            .map((e) => HotelOffer.fromJson(e as Map<String, dynamic>))
            .where((o) => o.roomType.maxAdults >= stay.adults)
            .toList(),
      );

  /// [id] belongs to one filled-in form: sending it again after a lost answer never books twice.
  Future<HotelBooking> book({
    required String id,
    required HotelOffer offer,
    required HotelStay stay,
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    String specialRequests = '',
  }) =>
      _call(
        _client.dio.post('/hotel-bookings', data: {
          'id': id,
          'room_type_id': offer.roomType.id,
          'check_in_date': stay.checkIn,
          'check_out_date': stay.checkOut,
          'adults': stay.adults,
          'children': stay.children,
          'first_name': firstName.trim(),
          'last_name': lastName.trim(),
          'email': email.trim(),
          'phone': phone.trim(),
          'special_requests': specialRequests.trim(),
          'expected_total': offer.totalAmount,
        }),
        _booking,
      );

  Future<List<HotelBooking>> listBookings() => _call(
        _client.dio.get('/hotel-bookings'),
        (d) => (d as List<dynamic>).map(_booking).toList(),
      );

  Future<HotelBooking> getBooking(String id) =>
      _call(_client.dio.get('/hotel-bookings/$id'), _booking);

  Future<HotelPromptPayQr> getPromptPayQr(String id) => _call(
        _client.dio.get('/hotel-bookings/$id/promptpay-qr'),
        (d) => HotelPromptPayQr.fromJson(d as Map<String, dynamic>),
      );

  Future<HotelBooking> sendSlip(
    String id, {
    required String amount,
    required Uint8List image,
    required String filename,
  }) =>
      _call(
        _client.dio.post(
          '/hotel-bookings/$id/slips',
          data: FormData.fromMap({
            'amount': amount,
            'slip': MultipartFile.fromBytes(image, filename: filename),
          }),
        ),
        _booking,
      );

  Future<HotelCancellationQuote> getCancellationQuote(String id) => _call(
        _client.dio.get('/hotel-bookings/$id/cancellation-quote'),
        (d) => HotelCancellationQuote.fromJson(d as Map<String, dynamic>),
      );

  Future<HotelBooking> cancel(
    String id, {
    required double expectedRefund,
    String reason = '',
    String payoutDetails = '',
  }) =>
      _call(
        _client.dio.post('/hotel-bookings/$id/cancel', data: {
          'reason': reason.trim(),
          'payout_details': payoutDetails.trim(),
          'expected_refund': expectedRefund,
        }),
        _booking,
      );
}
