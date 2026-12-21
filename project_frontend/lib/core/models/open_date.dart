import 'package:intl/intl.dart';


class OpenDate {
  final DateTime date;
  final int startHour;
  final int endHour;

  const OpenDate({
    required this.date,
    required this.startHour,
    required this.endHour,
  });

  factory OpenDate.fromJson(Map<String, dynamic> json) {
    return OpenDate(
      date: DateTime.parse(json['date'] as String),
      startHour: json['start_hour'] as int,
      endHour: json['end_hour'] as int,
    );
  }

  static List<OpenDate> listFromJson(dynamic data) {
    final List<dynamic> items = data['items'] ?? [];
    return items
        .map((j) => OpenDate.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  static String apiDate(DateTime day) => DateFormat('yyyy-MM-dd').format(day);
}

/// Datas em que o cliente pode agendar: todo sábado e as datas liberadas.
class BookingCalendar {
  /// Quantas semanas à frente aparecem para o cliente e no painel.
  static const int weeksAhead = 6;

  final Map<DateTime, OpenDate> _openDates;

  BookingCalendar([List<OpenDate> openDates = const []])
      : _openDates = {for (final o in openDates) dateOnly(o.date): o};

  static DateTime dateOnly(DateTime day) =>
      DateTime(day.year, day.month, day.day);

  OpenDate? released(DateTime day) => _openDates[dateOnly(day)];

  bool isOpen(DateTime day) =>
      day.weekday == DateTime.saturday || released(day) != null;

  /// Dias abertos em [days] dias corridos a partir de [from], em ordem.
  List<DateTime> openDays(DateTime from, {int days = weeksAhead * 7}) => [
        for (var i = 0; i < days; i++)
          DateTime(from.year, from.month, from.day + i)
      ].where(isOpen).toList();
}
