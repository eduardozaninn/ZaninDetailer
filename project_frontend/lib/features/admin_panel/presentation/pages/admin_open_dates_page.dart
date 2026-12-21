import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/models/open_date.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../../di/injection_container.dart' as di;
import '../providers/admin_open_dates_provider.dart';
import '../widgets/booked_clients_dialog.dart';

class AdminOpenDatesPage extends StatelessWidget {
  const AdminOpenDatesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => di.sl<AdminOpenDatesProvider>()..fetch(),
      child: const _AdminOpenDatesView(),
    );
  }
}

class _AdminOpenDatesView extends StatelessWidget {
  const _AdminOpenDatesView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminOpenDatesProvider>();
    final calendar = provider.calendar;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Datas de Atendimento',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: AppTheme.primaryRed),
      ),
      body: Center(
        child: calendar == null
            ? _buildLoadingOrError(provider)
            : ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: _buildCalendar(context, provider, calendar),
              ),
      ),
      bottomNavigationBar: provider.selected.isEmpty
          ? null
          : _ReleaseBar(
              provider: provider,
              onRelease: () => _release(context, provider),
            ),
    );
  }

  Widget _buildLoadingOrError(AdminOpenDatesProvider provider) {
    if (provider.isLoading) {
      return const CircularProgressIndicator(color: AppTheme.primaryRed);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          provider.errorMessage ?? 'Não foi possível carregar as datas.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white54),
        ),
        TextButton(
          onPressed: provider.fetch,
          child: const Text('Tentar novamente'),
        ),
      ],
    );
  }

  Widget _buildCalendar(BuildContext context, AdminOpenDatesProvider provider,
      BookingCalendar calendar) {
    final today = BookingCalendar.dateOnly(DateTime.now());
    final monday =
        DateTime(today.year, today.month, today.day - (today.weekday - 1));
    final lastDay = DateTime(today.year, today.month,
        today.day + BookingCalendar.weeksAhead * 7 - 1);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          'Toque nos dias que quer liberar. O sábado já fica aberto por padrão.',
          style: TextStyle(color: Colors.grey[400], fontSize: 13),
        ),
        const SizedBox(height: 16),
        const Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            _Legend(color: AppTheme.successGreen, label: 'Aberto'),
            _Legend(color: AppTheme.primaryRed, label: 'Selecionado'),
            _Legend(color: AppTheme.cardBackground, label: 'Fechado'),
          ],
        ),
        for (var start = monday;
            !start.isAfter(lastDay);
            start = DateTime(start.year, start.month, start.day + 7)) ...[
          const SizedBox(height: 20),
          Text(
            _weekLabel(start),
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: _buildDay(
                    context,
                    provider,
                    calendar,
                    DateTime(start.year, start.month, start.day + i),
                    today,
                    lastDay,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  String _weekLabel(DateTime start) {
    final format = DateFormat('dd/MM');
    final end = DateTime(start.year, start.month, start.day + 6);
    return '${format.format(start)} a ${format.format(end)}';
  }

  Widget _buildDay(
      BuildContext context,
      AdminOpenDatesProvider provider,
      BookingCalendar calendar,
      DateTime day,
      DateTime today,
      DateTime lastDay) {
    final enabled = !day.isBefore(today) && !day.isAfter(lastDay);
    final released = calendar.released(day);
    final isOpen = calendar.isOpen(day);
    final isSelected = provider.selected.contains(day);
    final weekday = StringUtils.capitalize(
        DateFormat('E', 'pt_BR').format(day).replaceAll('.', ''));

    final Color fill;
    final Color border;
    if (isSelected) {
      fill = border = AppTheme.primaryRed;
    } else if (isOpen) {
      fill = AppTheme.successGreen.withValues(alpha: 0.18);
      border = AppTheme.successGreen;
    } else {
      fill = AppTheme.cardBackground;
      border = Colors.white.withValues(alpha: 0.12);
    }

    return Opacity(
      opacity: enabled ? 1 : 0.25,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Material(
          color: fill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: !enabled || provider.isLoading
                ? null
                : () {
                    if (isSelected || !isOpen) {
                      provider.toggle(day);
                    } else if (released != null) {
                      _showReleasedDay(context, provider, released);
                    } else {
                      _showMessage(
                          context, 'O sábado já fica aberto por padrão.');
                    }
                  },
            child: SizedBox(
              height: 64,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(weekday,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11)),
                  Text('${day.day}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold)),
                  if (released != null)
                    FittedBox(
                      child: Text('${released.startHour}h-${released.endHour}h',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 9)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _release(
      BuildContext context, AdminOpenDatesProvider provider) async {
    final outside = await provider.bookedOutsideSelectedHours();
    if (!context.mounted) return;
    if (outside == null) {
      _showMessage(context, _checkFailed, success: false);
      return;
    }

    BookedChoice? choice;
    if (outside.isNotEmpty) {
      choice = await showBookedClientsDialog(
        context,
        title: outside.length == 1
            ? '1 cliente fica fora do novo horário'
            : '${outside.length} clientes ficam fora do novo horário',
        keepLabel: 'Mudar só para novos',
        clients: outside,
      );
      if (choice == null || !context.mounted) return;
    }

    final success = await provider.openSelected();
    if (!context.mounted) return;
    if (success && choice == BookedChoice.goToAgenda) {
      context.pop(outside.first.appointment.scheduledStart!.toLocal());
      return;
    }
    _showMessage(
        context,
        success
            ? 'Datas liberadas para agendamento!'
            : provider.errorMessage ?? 'Não foi possível liberar as datas.',
        success: success);
  }

  Future<void> _showReleasedDay(BuildContext context,
      AdminOpenDatesProvider provider, OpenDate released) async {
    final label = DateFormat('EEEE, dd/MM', 'pt_BR').format(released.date);
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.dialogBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(StringUtils.capitalize(label),
            style: const TextStyle(color: Colors.white)),
        content: Text(
          'Aberto das ${released.startHour}h às ${released.endHour}h.\n\n'
          'Se fechar, ninguém mais agenda neste dia.',
          style: TextStyle(color: Colors.grey[400]),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.white38),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Voltar'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, 'edit'),
            child: const Text('Mudar horário'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, 'close'),
            child: const Text('Fechar dia'),
          ),
        ],
      ),
    );
    if (!context.mounted) return;

    if (action == 'edit') {
      provider.editHours(released);
    } else if (action == 'close') {
      await _close(
          context, provider, BookingCalendar.dateOnly(released.date));
    }
  }

  static const _checkFailed =
      'Não foi possível conferir os clientes marcados. Nada foi alterado.';

  Future<void> _close(BuildContext context, AdminOpenDatesProvider provider,
      DateTime day) async {
    final booked = await provider.bookedOn([day]);
    if (!context.mounted) return;
    if (booked == null) {
      _showMessage(context, _checkFailed, success: false);
      return;
    }

    BookedChoice? choice;
    if (booked.isNotEmpty) {
      choice = await showBookedClientsDialog(
        context,
        title: booked.length == 1
            ? 'Você tem 1 cliente neste dia'
            : 'Você tem ${booked.length} clientes neste dia',
        keepLabel: 'Fechar só para novos',
        clients: booked,
      );
      if (choice == null || !context.mounted) return;
    }

    final success = await provider.close(day);
    if (!context.mounted) return;
    if (success && choice == BookedChoice.goToAgenda) {
      context.pop(day);
      return;
    }
    _showMessage(
        context,
        success
            ? 'Dia fechado.'
            : provider.errorMessage ?? 'Não foi possível fechar o dia.',
        success: success);
  }

  void _showMessage(BuildContext context, String message, {bool? success}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: switch (success) {
          true => AppTheme.successGreen,
          false => AppTheme.primaryRed,
          null => AppTheme.dialogBackground,
        },
      ));
  }
}

class _ReleaseBar extends StatelessWidget {
  const _ReleaseBar({required this.provider, required this.onRelease});
  final AdminOpenDatesProvider provider;
  final VoidCallback onRelease;

  @override
  Widget build(BuildContext context) {
    final count = provider.selected.length;

    return Container(
      color: AppTheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Atender das',
                      style: TextStyle(color: Colors.white70)),
                  const SizedBox(width: 10),
                  _hourDropdown(
                      provider.startHour, 0, 22, provider.setStartHour),
                  const SizedBox(width: 10),
                  const Text('às', style: TextStyle(color: Colors.white70)),
                  const SizedBox(width: 10),
                  _hourDropdown(provider.endHour, provider.startHour + 1, 23,
                      provider.setEndHour),
                ],
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: provider.isLoading ? null : onRelease,
                child: Text(
                  count == 1 ? 'Liberar 1 dia' : 'Liberar $count dias',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hourDropdown(
      int value, int first, int last, ValueChanged<int> onChanged) {
    return DropdownButton<int>(
      value: value,
      dropdownColor: AppTheme.dialogBackground,
      style: const TextStyle(
          color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
      items: [
        for (var hour = first; hour <= last; hour++)
          DropdownMenuItem(value: hour, child: Text('${hour}h')),
      ],
      onChanged: (hour) {
        if (hour != null) onChanged(hour);
      },
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.white24),
          ),
        ),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}
