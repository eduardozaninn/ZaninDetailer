import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../data/models/service_model.dart';
import '../../domain/repositories/i_booking_repository.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/vehicle_type.dart';
import '../../../../core/models/open_date.dart';

class BookingProvider extends ChangeNotifier {
  final IBookingRepository _repository;

  BookingProvider({required IBookingRepository repository})
      : _repository = repository;

  ServiceModel? _selectedService;
  ServiceModel? get selectedService => _selectedService;

  DateTime _selectedDate = DateTime.now();
  DateTime get selectedDate => _selectedDate;

  BookingCalendar _calendar = BookingCalendar();
  BookingCalendar get calendar => _calendar;

  bool _userPickedDate = false;

  String? _selectedTime;
  String? get selectedTime => _selectedTime;

  bool _isLoadingHours = false;
  bool get isLoadingHours => _isLoadingHours;

  List<String> _availableHours = [];
  List<String> get availableHours => _availableHours;

  String _selectedVehicleSize = VehicleSizes.options.first.value;
  String get selectedVehicleSize => _selectedVehicleSize;

  void selectVehicleSize(String value) {
    _selectedVehicleSize = value;
    notifyListeners();
  }

  final nameController = TextEditingController();
  final vehicleController = TextEditingController();
  final plateController = TextEditingController();
  final whatsappController = TextEditingController();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void setService(ServiceModel service) {
    _selectedService = service;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCalendar();
    });
  }

  Future<void> _loadCalendar() async {
    _isLoadingHours = true;
    notifyListeners();

    final result = await _repository.getOpenDates();
    result.fold(
      // Sem as datas liberadas, o cliente ainda consegue agendar aos sábados.
      (failure) => debugPrint("Erro ao buscar datas: ${failure.message}"),
      (openDates) => _calendar = BookingCalendar(openDates),
    );

    if (_userPickedDate) {
      notifyListeners();
      return;
    }
    if (!_calendar.isOpen(_selectedDate)) {
      _selectedDate = _calendar.openDays(DateTime.now()).first;
    }
    await _fetchAvailableHours();
  }

  void selectDate(DateTime date) {
    _userPickedDate = true;
    _selectedDate = date;
    _selectedTime = null;
    _fetchAvailableHours();
    notifyListeners();
  }

  void selectTime(String time) {
    _selectedTime = time;
    notifyListeners();
  }

  Future<void> _fetchAvailableHours() async {
    if (_selectedService == null) return;

    _isLoadingHours = true;
    _availableHours = [];
    notifyListeners();

    final requestedDate = _selectedDate;
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(requestedDate);

      final result =
          await _repository.getAvailableSlots(_selectedService!.id, dateStr);

      // O cliente já trocou de dia: esta resposta é do dia anterior.
      if (requestedDate != _selectedDate) return;

      result.fold(
        (failure) => _availableHours = [],
        (times) => _availableHours = times,
      );
    } catch (e) {
      debugPrint("Erro interno ao formatar data ou buscar slots: $e");
      _availableHours = [];
    }

    _isLoadingHours = false;
    notifyListeners();
  }

  Future<bool> confirmBooking(
      ServiceModel service, DateTime date, String time) async {
    if (nameController.text.isEmpty ||
        whatsappController.text.isEmpty ||
        plateController.text.isEmpty) {
      _errorMessage = 'Preencha os campos de Nome, WhatsApp e Placa.';
      notifyListeners();
      return false;
    }

    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    try {
      final timeParts = time.split(':');
      final combinedDate = DateTime(date.year, date.month, date.day,
          int.parse(timeParts[0]), int.parse(timeParts[1]));

      final isoDateStr = DateTimeUtils.toIsoWithBrazilOffset(combinedDate);

      final result = await _repository.submitBooking(
        serviceId: service.id,
        scheduledStartIso: isoDateStr,
        clientName: nameController.text.trim(),
        whatsapp: whatsappController.text.trim(),
        licensePlate: plateController.text.trim(),
        vehicleModel: vehicleController.text.isEmpty
            ? "Não identificado"
            : vehicleController.text.trim(),
        vehicleSize: service.vehicleType == VehicleType.motorcycle
            ? VehicleSizes.options.first.value
            : _selectedVehicleSize,
      );

      _isLoading = false;
      notifyListeners();

      return result.fold((failure) {
        debugPrint("Erro no agendamento: ${failure.message}");
        _errorMessage = failure.message;
        notifyListeners();
        return false;
      }, (_) => true);
    } catch (e) {
      debugPrint("Erro fatal no confirmBooking: $e");
      _errorMessage = 'Erro inesperado ao confirmar o agendamento.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    vehicleController.dispose();
    plateController.dispose();
    whatsappController.dispose();
    super.dispose();
  }
}
