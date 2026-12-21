import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/string_utils.dart';
import '../../../../di/injection_container.dart' as di;
import '../providers/admin_open_dates_provider.dart';
import '../providers/admin_provider.dart';

/// Abre a tela de datas. Se ela voltar com um dia, mostra a agenda dele.
Future<void> openDatesScreen(BuildContext context) async {
  final day = await context.push<DateTime>(AppRouter.adminOpenDates);
  if (day != null && context.mounted) {
    await context.read<AdminProvider>().selectDate(day);
  }
}

/// Mostra no painel quais dias o cliente vai encontrar abertos nos próximos
/// 7 dias, para conferir antes de compartilhar o link.
class OpenDatesBanner extends StatelessWidget {
  const OpenDatesBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => di.sl<AdminOpenDatesProvider>()..fetch(),
      child: const _BannerContent(),
    );
  }
}

class _BannerContent extends StatelessWidget {
  const _BannerContent();

  static String _dayLabel(DateTime day) => StringUtils.capitalize(
      DateFormat('E d', 'pt_BR').format(day).replaceAll('.', ''));

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminOpenDatesProvider>();
    final calendar = provider.calendar;
    if (calendar == null) return const SizedBox.shrink();

    final days = calendar.openDays(DateTime.now(), days: 7);
    final onlySaturday = days.every((d) => d.weekday == DateTime.saturday);
    final color = onlySaturday ? AppTheme.warningYellow : AppTheme.successGreen;

    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          await openDatesScreen(context);
          if (context.mounted) await provider.fetch();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(
                  onlySaturday
                      ? Icons.warning_amber_rounded
                      : Icons.event_available_outlined,
                  color: color,
                  size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  onlySaturday
                      ? 'Só o sábado está aberto nos próximos 7 dias. Toque para liberar outros dias.'
                      : 'Abertos nos próximos 7 dias: ${days.map(_dayLabel).join(', ')}',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white38, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
