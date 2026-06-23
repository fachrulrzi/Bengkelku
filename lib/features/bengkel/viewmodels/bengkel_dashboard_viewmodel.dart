import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BengkelDashboardViewModel extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String _status =
      'pending'; // pending, profile_complete, document_uploaded, verified, rejected
  String get status => _status;

  String? _bengkelId;
  String get bengkelId => _bengkelId ?? '';

  String? _bengkelName;
  String get bengkelName => _bengkelName ?? '';

  String? _bengkelAddress;
  String get bengkelAddress => _bengkelAddress ?? '';

  String? _description;
  String get description => _description ?? '';

  String? _operatingHours;
  String get operatingHours => _operatingHours ?? '';

  String? _documentUrl;
  String? get documentUrl => _documentUrl;

  String? _rejectionReason;
  String? get rejectionReason => _rejectionReason;

  double? _latitude;
  double? get latitude => _latitude;

  double? _longitude;
  double? get longitude => _longitude;

  double? _rating;
  double get rating => _rating ?? 4.5;

  int? _reviewsCount;
  int get reviewsCount => _reviewsCount ?? 0;

  // Profile dianggap lengkap jika name, address, description & operating_hours terisi
  bool get isProfileComplete =>
      (_bengkelName?.isNotEmpty ?? false) &&
      (_bengkelAddress?.isNotEmpty ?? false) &&
      (_description?.isNotEmpty ?? false) &&
      (_operatingHours?.isNotEmpty ?? false);

  BengkelDashboardViewModel();

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> fetchBengkelStatus() async {
    setLoading(true);
    try {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        final data = await _supabase
            .from('bengkels')
            .select()
            .eq('owner_id', user.id)
            .maybeSingle();

        if (data != null) {
          _bengkelId = data['id']?.toString() ?? '';
          _status = data['status'] ?? 'pending';
          _bengkelName = data['name'];
          _bengkelAddress = data['address'];
          _description = data['description'];
          _operatingHours = data['operating_hours'];
          _documentUrl = data['document_url'];
          _rejectionReason = data['rejection_reason'];
          _latitude = (data['latitude'] as num?)?.toDouble();
          _longitude = (data['longitude'] as num?)?.toDouble();
          _rating = (data['rating'] as num?)?.toDouble() ?? 4.5;
          _reviewsCount = (data['reviews_count'] as num?)?.toInt() ?? 0;
        }
      }
    } catch (e) {
      debugPrint('Error fetching bengkel status: $e');
    }
    setLoading(false);
  }

  Future<void> updateProfile({
    required String name,
    required String address,
    required String description,
    required String operatingHours,
  }) async {
    setLoading(true);
    try {
      final user = _supabase.auth.currentUser;
      if (user == null)
        throw Exception('User tidak ditemukan, silakan login ulang.');

      // Hitung status baru agar tidak merusak alur dokumen yang sudah diunggah atau status verifikasi
      String newStatus = 'tahap 1';
      if (_status == 'diterima' || _status == 'active') {
        newStatus = _status;
      } else if (_documentUrl != null && _documentUrl!.isNotEmpty) {
        newStatus = 'tahap 2';
      }

      await _supabase
          .from('bengkels')
          .update({
            'name': name,
            'address': address,
            'description': description,
            'operating_hours': operatingHours,
            'status': newStatus,
          })
          .eq('owner_id', user.id);

      _bengkelName = name;
      _bengkelAddress = address;
      _description = description;
      _operatingHours = operatingHours;
      _status = newStatus;
      notifyListeners();

      debugPrint('Profil bengkel berhasil diperbarui');
    } catch (e) {
      debugPrint('Error updateProfile: $e');
      rethrow;
    } finally {
      setLoading(false);
    }
  }

  Future<void> updateLocation(double lat, double lng) async {
    setLoading(true);
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('User tidak ditemukan.');

      await _supabase
          .from('bengkels')
          .update({'latitude': lat, 'longitude': lng})
          .eq('owner_id', user.id);

      _latitude = lat;
      _longitude = lng;
      notifyListeners();
      debugPrint('[BengkelVM] Lokasi berhasil disimpan: $lat, $lng');
    } catch (e) {
      debugPrint('[BengkelVM] Error updateLocation: $e');
      rethrow;
    } finally {
      setLoading(false);
    }
  }

  Future<void> uploadDocument(
    String docType,
    Uint8List fileBytes,
    String fileName,
  ) async {
    setLoading(true);
    try {
      final user = _supabase.auth.currentUser;
      if (user == null)
        throw Exception('User tidak ditemukan, silakan login ulang.');

      final fileExt = fileName.split('.').last;
      final filePath =
          '${user.id}/$docType-${DateTime.now().millisecondsSinceEpoch}.$fileExt';

      debugPrint('Uploading to bucket: bengkel_documents, path: $filePath');

      // 1. Upload binary ke Supabase Storage bucket 'bengkel_documents'
      await _supabase.storage
          .from('bengkel_documents')
          .uploadBinary(
            filePath,
            fileBytes,
            fileOptions: const FileOptions(upsert: true),
          );

      debugPrint('Upload storage berhasil');

      // 2. Ambil public URL
      final publicUrl = _supabase.storage
          .from('bengkel_documents')
          .getPublicUrl(filePath);

      debugPrint('Public URL: $publicUrl');

      // 3. Simpan URL ke kolom document_url dan ubah status ke 'tahap 2'
      await _supabase
          .from('bengkels')
          .update({'document_url': publicUrl, 'status': 'tahap 2'})
          .eq('owner_id', user.id);

      _documentUrl = publicUrl;
      _status = 'tahap 2';
      notifyListeners();

      debugPrint('Update tabel bengkels berhasil');
    } catch (e) {
      debugPrint('Error uploadDocument: $e');
      rethrow;
    } finally {
      setLoading(false);
    }
  }
}
