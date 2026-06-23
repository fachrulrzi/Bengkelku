import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

class AuthViewModel extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _obscurePassword = true;
  bool get obscurePassword => _obscurePassword;

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    _setLoading(true);
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.user != null) {
        // Coba ambil data dari tabel users
        final userData = await _supabase
            .from('users')
            .select()
            .eq('id', response.user!.id)
            .maybeSingle();

        if (userData != null) {
          _currentUser = UserModel.fromJson(userData);
        } else {
          // Fallback jika data belum ada di tabel users
          final data = response.user!.userMetadata;
          _currentUser = UserModel(
            id: response.user!.id,
            name: data?['full_name'] ?? 'User',
            email: response.user!.email ?? email,
            phone: data?['phone'],
            role: UserRole.values.firstWhere(
              (e) => e.name == (data?['role'] ?? 'customer'),
              orElse: () => UserRole.customer,
            ),
          );
        }
      }
    } catch (error) {
      _setLoading(false);
      rethrow;
    }
    _setLoading(false);
  }

  Future<void> checkSession() async {
    final session = _supabase.auth.currentSession;
    if (session != null) {
      _setLoading(true);
      try {
        final userData = await _supabase
            .from('users')
            .select()
            .eq('id', session.user.id)
            .maybeSingle();

        if (userData != null) {
          _currentUser = UserModel.fromJson(userData);
        } else {
          final data = session.user.userMetadata;
          _currentUser = UserModel(
            id: session.user.id,
            name: data?['full_name'] ?? 'User',
            email: session.user.email ?? '',
            phone: data?['phone'],
            address: data?['address'],
            role: UserRole.values.firstWhere(
              (e) => e.name == (data?['role'] ?? 'customer'),
              orElse: () => UserRole.customer,
            ),
          );
        }
      } catch (e) {
        debugPrint('Error checking session: $e');
        _currentUser = null;
      } finally {
        _setLoading(false);
      }
    } else {
      _currentUser = null;
      // Do not call notifyListeners here synchronously - it causes setState during build
      Future.microtask(() => notifyListeners());
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      await _supabase.auth.signOut();
      _currentUser = null;
      notifyListeners();
    } catch (error) {
      _setLoading(false);
      rethrow;
    }
    _setLoading(false);
  }

  Future<void> registerCustomer({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _setLoading(true);
    try {
      await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': name,
          'phone': phone,
          'role': UserRole.customer.name,
        },
      );
    } catch (error) {
      _setLoading(false);
      rethrow;
    }
    _setLoading(false);
  }

  Future<void> registerAdmin({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _setLoading(true);
    try {
      await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': name,
          'phone': phone,
          'role': UserRole.admin.name,
        },
      );
    } catch (error) {
      _setLoading(false);
      rethrow;
    }
    _setLoading(false);
  }

  Future<void> registerPartner({
    required String workshopName,
    required String ownerName,
    required String email,
    required String phone,
    required String address,
    required String specialization,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': ownerName,
          'phone': phone,
          'role': UserRole.bengkel.name,
        },
      );

      final userId = response.user?.id;
      if (userId != null) {
        // Insert directly to bengkels table (public.users is handled by the DB trigger)
        await _supabase.from('bengkels').insert({
          'owner_id': userId,
          'name': workshopName,
          'address': address,
          'phone': phone,
          'specialization': [specialization], // specialization is a text array
          'status': 'pending', // Default status
        });
      }
    } catch (error) {
      _setLoading(false);
      rethrow;
    }
    _setLoading(false);
  }

  Future<void> updateProfile({
    required String name,
    required String phone,
  }) async {
    _setLoading(true);
    try {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        await _supabase.from('users').update({
          'full_name': name,
          'phone': phone,
        }).eq('id', user.id);

        if (_currentUser != null) {
          _currentUser = UserModel(
            id: _currentUser!.id,
            name: name,
            email: _currentUser!.email,
            phone: phone,
            address: _currentUser!.address,
            role: _currentUser!.role,
          );
          notifyListeners();
        }
      }
    } catch (error) {
      _setLoading(false);
      rethrow;
    }
    _setLoading(false);
  }

  Future<void> updateAddress(String address) async {
    _setLoading(true);
    try {
      final user = _supabase.auth.currentUser;
      if (user != null) {
        await _supabase.from('users').update({
          'address': address,
        }).eq('id', user.id);

        if (_currentUser != null) {
          _currentUser = UserModel(
            id: _currentUser!.id,
            name: _currentUser!.name,
            email: _currentUser!.email,
            phone: _currentUser!.phone,
            address: address,
            role: _currentUser!.role,
          );
          notifyListeners();
        }
      }
    } catch (error) {
      _setLoading(false);
      rethrow;
    }
    _setLoading(false);
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
