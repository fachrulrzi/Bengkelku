import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/booking_model.dart';

class CustomerBookingViewModel extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<BookingModel> _bookings = [];
  List<BookingModel> get bookings => _bookings;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> fetchBookings() async {
    _setLoading(true);
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      final response = await _supabase
          .from('service_bookings')
          .select('''
            *,
            bengkels ( name ),
            customer_vehicles ( brand, model, police_number )
          ''')
          .eq('customer_id', user.id)
          .order('created_at', ascending: false);

      final List<dynamic> data = response;
      _bookings = data.map((e) => BookingModel.fromJson(e)).toList();
    } catch (e) {
      debugPrint('Error fetching bookings: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> createBooking({
    required String bengkelId,
    required String vehicleId,
    required String serviceCategory,
    required DateTime bookingDate,
    required String bookingTime,
    String? complaint,
  }) async {
    _setLoading(true);
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      await _supabase.from('service_bookings').insert({
        'customer_id': user.id,
        'bengkel_id': bengkelId,
        'vehicle_id': vehicleId,
        'service_category': serviceCategory,
        'booking_date': bookingDate.toIso8601String().split('T').first,
        'booking_time': bookingTime,
        'status': 'Menunggu Konfirmasi',
        'complaint': complaint,
      });

      await fetchBookings();
    } catch (e) {
      debugPrint('Error creating booking: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> cancelBooking(String bookingId) async {
    _setLoading(true);
    try {
      await _supabase
          .from('service_bookings')
          .update({'status': 'Dibatalkan'})
          .eq('id', bookingId);
          
      await fetchBookings();
    } catch (e) {
      debugPrint('Error cancelling booking: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }
}
