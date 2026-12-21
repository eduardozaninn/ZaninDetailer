import 'package:flutter/material.dart';
import '../../../../core/models/open_date.dart';
import '../../data/models/admin_appointment_model.dart';
import '../../data/models/admin_service_model.dart';
import '../../domain/repositories/i_admin_repository.dart';
import '../widgets/booked_clients_dialog.dart';

class AdminOpenDatesProvider extends ChangeNotifier {
  final IAdminRepository _repository;

  AdminOpenDatesProvider({required IAdminRepository repository})
      : _repository = repository;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// Nulo até a primeira carga dar certo, para não afirmar que só o sábado
  /// está aberto quando na verdade não deu para consultar.
  BookingCalendar? _calendar;
  BookingCalendar? get calendar => _calendar;

  final Set<DateTime> _selected = {};
  Set<DateTime> get selected => _selected;

  int _startHour = 8;
  int get startHour => _startHour;

  int _endHour = 18;
  int get endHour => _endHour;

  void toggle(DateTime day) {
    if (!_selected.remove(day)) _selected.add(day);
    notifyListeners();
  }

  void setStartHour(int hour) {
    _startHour = hour;
    if (_endHour <= hour) _endHour = hour + 1;
    notifyListeners();
  }

  void setEndHour(int hour) {
    _endHour = hour;
    notifyListeners();
  }

  void editHours(OpenDate openDate) {
    _selected.add(BookingCalendar.dateOnly(openDate.date));
    _startHour = openDate.startHour;
    _endHour = openDate.endHour;
    notifyListeners();
  }

  Future<void> fetch() async {
    _start();
    final result = await _repository.getOpenDates();
    result.fold(
      (failure) => _errorMessage = failure.message,
      (dates) => _calendar = BookingCalendar(dates),
    );
    _finish();
  }

  /// Clientes marcados e ainda não atendidos nas datas. Retorna nulo se a
  /// consulta falhar, para nunca mudar um dia sem saber quem está nele.
  Future<List<BookedClient>?> bookedOn(List<DateTime> days) async {
    _start();
    final appointments = <AdminAppointmentModel>[];
    for (final day in days) {
      final result = await _repository.getTodayAppointments(day);
      final ok = result.fold((failure) {
        _errorMessage = failure.message;
        return false;
      }, (list) {
        appointments.addAll(list.where((a) =>
            a.scheduledStart != null &&
            (a.status == 'pending' || a.status == 'confirmed')));
        return true;
      });
      if (!ok) {
        _finish();
        return null;
      }
    }

    var services = <AdminServiceModel>[];
    if (appointments.isNotEmpty) {
      final result = await _repository.getServices();
      result.fold((_) {}, (list) => services = list);
    }
    _finish();

    appointments
        .sort((a, b) => a.scheduledStart!.compareTo(b.scheduledStart!));
    return [
      for (final appointment in appointments)
        BookedClient(
          appointment: appointment,
          serviceName: services
                  .where((s) => s.id == appointment.serviceId)
                  .map((s) => s.name)
                  .firstOrNull ??
              appointment.serviceLabel,
        )
    ];
  }

  /// Clientes das datas selecionadas cujo início ficaria fora do horário
  /// escolhido.
  Future<List<BookedClient>?> bookedOutsideSelectedHours() async {
    final booked = await bookedOn(_selected.toList()..sort());
    return booked?.where((client) {
      final hour = client.appointment.scheduledStart!.toLocal().hour;
      return hour < _startHour || hour >= _endHour;
    }).toList();
  }

  Future<bool> openSelected() async {
    _start();
    final result = await _repository.openDates(
        _selected.toList()..sort(), _startHour, _endHour);
    final success = result.fold((failure) {
      _errorMessage = failure.message;
      return false;
    }, (dates) {
      _calendar = BookingCalendar(dates);
      _selected.clear();
      return true;
    });
    _finish();
    return success;
  }

  Future<bool> close(DateTime day) async {
    _start();
    final result = await _repository.closeDate(day);
    final success = result.fold((failure) {
      _errorMessage = failure.message;
      return false;
    }, (_) => true);
    if (success) {
      _selected.remove(day);
      await fetch();
    } else {
      _finish();
    }
    return success;
  }

  void _start() {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
  }

  void _finish() {
    _isLoading = false;
    notifyListeners();
  }
}
