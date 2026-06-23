import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geolocator/geolocator.dart';

class CustomerDashboardViewModel extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<Map<String, dynamic>> _bengkels = [];
  List<Map<String, dynamic>> get bengkels => _bengkels;

  double? _userLat;
  double? get userLat => _userLat;

  double? _userLng;
  double? get userLng => _userLng;

  bool _hasLocation = false;
  bool get hasLocation => _hasLocation;

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<Position?> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('[GPS] Location services are disabled.');
        return null;
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint('[GPS] Location permissions are denied.');
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint('[GPS] Location permissions are permanently denied.');
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 5),
        ),
      );
    } catch (e) {
      debugPrint('[GPS] Error determining position: $e');
      return null;
    }
  }

  Future<void> fetchBengkels() async {
    setLoading(true);
    _hasLocation = false;
    try {
      debugPrint('====================================');
      debugPrint('[DEBUG] fetchBengkels DIJALANKAN (Dengan Deteksi Lokasi)');

      final position = await _determinePosition();
      List<dynamic> data = [];

      if (position != null) {
        _userLat = position.latitude;
        _userLng = position.longitude;
        _hasLocation = true;
        debugPrint('[GPS] User Location: $_userLat, $_userLng');

        // Panggil RPC find_nearby_bengkels
        try {
          final response = await _supabase.rpc('find_nearby_bengkels', params: {
            'customer_lat': _userLat,
            'customer_lng': _userLng,
            'radius_km': 100.0,
          });
          data = response as List<dynamic>;
          debugPrint('[RPC] Berhasil memanggil find_nearby_bengkels. Jumlah: ${data.length}');
        } catch (rpcError) {
          debugPrint('[RPC] Gagal memanggil RPC find_nearby_bengkels: $rpcError. Fallback ke standard select.');
          // Fallback ke select biasa
          final fallbackData = await _supabase
              .from('bengkels')
              .select()
              .neq('status', 'di tolak');
          data = fallbackData as List<dynamic>;
        }
      } else {
        debugPrint('[GPS] Posisi tidak didapatkan, fetch standard...');
        final fallbackData = await _supabase
            .from('bengkels')
            .select()
            .neq('status', 'di tolak');
        data = fallbackData as List<dynamic>;
      }

      _bengkels = List<Map<String, dynamic>>.from(data);
    } catch (e, stack) {
      debugPrint('[DEBUG] ERROR saat fetchBengkels: $e');
      debugPrint('[DEBUG] STACKTRACE: $stack');
      _loadMockBengkels();
    } finally {
      if (_bengkels.isEmpty) {
        debugPrint(
          '[DEBUG] Data bengkels dari Supabase kosong, memuat Mock Bengkels (Dummy)...',
        );
        _loadMockBengkels();
      } else {
        debugPrint(
          '[DEBUG] Menggunakan data bengkels asli dari database (Jumlah: ${_bengkels.length})',
        );
      }
      debugPrint('====================================');
      setLoading(false);
    }
  }

  void _loadMockBengkels() {
    _bengkels = [
      {
        'id': 'mock-b-1',
        'name': 'AutoCare Pro',
        'address': 'Jl. Sudirman No. 123, Jakarta',
        'specialization': ['Hanya Mobil'],
        'status': 'diterima',
        'rating': 4.8,
        'reviews_count': 256,
        'distance_km': 1.2,
        'latitude': -6.2088,
        'longitude': 106.8456,
        'image_url':
            'https://images.unsplash.com/photo-1486006920555-c77dce18193b?auto=format&fit=crop&q=80&w=200',
        'services': ['Engine Service', 'Oil Change', 'Brake Service'],
      },
      {
        'id': 'mock-b-2',
        'name': 'Moto Expert',
        'address': 'Jl. Gatot Subroto No. 45, Jakarta',
        'specialization': ['Hanya Motor'],
        'status': 'diterima',
        'rating': 4.6,
        'reviews_count': 189,
        'distance_km': 2.5,
        'latitude': -6.2288,
        'longitude': 106.8156,
        'image_url':
            'https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&q=80&w=200',
        'services': ['Engine Tuning', 'Tire Replacement', 'Chain Service'],
      },
      {
        'id': 'mock-b-3',
        'name': 'Speed Garage',
        'address': 'Jl. Thamrin No. 78, Jakarta',
        'specialization': ['Mobil & Motor'],
        'status': 'diterima',
        'rating': 4.9,
        'reviews_count': 421,
        'distance_km': 3.1,
        'latitude': -6.1888,
        'longitude': 106.8356,
        'image_url':
            'https://images.unsplash.com/photo-1562591176-b3336cc04f4e?auto=format&fit=crop&q=80&w=200',
        'services': ['Full Service', 'Detailing', 'Body Repair'],
      },
    ];
  }
}
