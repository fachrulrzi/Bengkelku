import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../viewmodels/customer_profile_viewmodel.dart';
import '../viewmodels/customer_booking_viewmodel.dart';
import '../models/vehicle_model.dart';

class BookingFormScreen extends StatefulWidget {
  final Map<String, dynamic> bengkel;

  const BookingFormScreen({super.key, required this.bengkel});

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  VehicleModel? _selectedVehicle;
  String? _selectedCategory;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  final _complaintController = TextEditingController();

  @override
  void dispose() {
    _complaintController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedVehicle == null || _selectedCategory == null || _selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harap lengkapi semua pilihan jadwal & kendaraan')),
      );
      return;
    }

    final bookingVM = context.read<CustomerBookingViewModel>();
    final bengkelId = widget.bengkel['id']?.toString() ?? '';
    
    try {
      await bookingVM.createBooking(
        bengkelId: bengkelId,
        vehicleId: _selectedVehicle!.id,
        serviceCategory: _selectedCategory!,
        bookingDate: _selectedDate!,
        bookingTime: '${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}',
        complaint: _complaintController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking berhasil dibuat! Menunggu konfirmasi bengkel.')),
        );
        Navigator.pop(context); // close form
        Navigator.pop(context); // close detail
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat booking: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileVM = context.watch<CustomerProfileViewModel>();
    final bookingVM = context.watch<CustomerBookingViewModel>();
    final services = List<String>.from(widget.bengkel['specialization'] as List? ?? []);
    final vehicles = profileVM.vehicles;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Buat Booking Servis', style: TextStyle(color: AppColors.textPrimary)),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: bookingVM.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Bengkel Info
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.store, color: AppColors.primary, size: 32),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.bengkel['name'] ?? 'Bengkel',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.bengkel['address'] ?? '-',
                                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Kendaraan
                    const Text('Pilih Kendaraan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<VehicleModel>(
                      value: _selectedVehicle,
                      hint: const Text('Pilih dari garasi Anda'),
                      items: vehicles.map((v) {
                        return DropdownMenuItem(
                          value: v,
                          child: Text('${v.brand} ${v.model} (${v.licensePlate})'),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedVehicle = val),
                      validator: (val) => val == null ? 'Pilih kendaraan' : null,
                      decoration: _inputDecoration(),
                    ),
                    if (vehicles.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 8.0),
                        child: Text(
                          'Anda belum menambahkan kendaraan di Profile.',
                          style: TextStyle(color: Colors.red, fontSize: 12),
                        ),
                      ),
                    const SizedBox(height: 20),

                    // Kategori Layanan
                    const Text('Kategori Layanan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      hint: const Text('Pilih layanan'),
                      items: services.map((s) {
                        return DropdownMenuItem(value: s, child: Text(s));
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedCategory = val),
                      validator: (val) => val == null ? 'Pilih kategori layanan' : null,
                      decoration: _inputDecoration(),
                    ),
                    const SizedBox(height: 20),

                    // Tanggal & Waktu
                    const Text('Jadwal Kedatangan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectDate(context),
                            child: InputDecorator(
                              decoration: _inputDecoration(),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _selectedDate == null
                                        ? 'Pilih Tanggal'
                                        : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                                    style: TextStyle(color: _selectedDate == null ? Colors.grey : Colors.black),
                                  ),
                                  const Icon(Icons.calendar_today, size: 18, color: AppColors.textSecondary),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectTime(context),
                            child: InputDecorator(
                              decoration: _inputDecoration(),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _selectedTime == null
                                        ? 'Pilih Jam'
                                        : _selectedTime!.format(context),
                                    style: TextStyle(color: _selectedTime == null ? Colors.grey : Colors.black),
                                  ),
                                  const Icon(Icons.access_time, size: 18, color: AppColors.textSecondary),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Keluhan
                    const Text('Catatan / Keluhan (Opsional)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _complaintController,
                      maxLines: 3,
                      decoration: _inputDecoration().copyWith(
                        hintText: 'Misal: Mesin terdengar kasar, rem blong, dll.',
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Tombol Submit
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1B3A5E),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Buat Booking',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary),
      ),
    );
  }
}
