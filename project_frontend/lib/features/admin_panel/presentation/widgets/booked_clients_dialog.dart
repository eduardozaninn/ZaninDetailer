import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/admin_appointment_model.dart';

enum BookedChoice {
  /// Aplica a mudança e mantém o que já está marcado.
  keep,

  /// Aplica a mudança e leva à agenda, para cancelar ou reagendar.
  goToAgenda,
}

class BookedClient {
  final AdminAppointmentModel appointment;
  final String serviceName;

  const BookedClient({required this.appointment, required this.serviceName});

  /// Link do WhatsApp com o DDI do Brasil, se o telefone veio sem ele.
  Uri get whatsAppUri {
    final digits = appointment.phone.replaceAll(RegExp(r'\D'), '');
    return Uri.parse('https://wa.me/${digits.length <= 11 ? '55' : ''}$digits');
  }
}

/// Mostra quem já está marcado antes de fechar um dia ou mudar o horário.
/// Retorna nulo se o admin desistir.
Future<BookedChoice?> showBookedClientsDialog(
  BuildContext context, {
  required String title,
  required String keepLabel,
  required List<BookedClient> clients,
}) {
  final when = DateFormat('dd/MM HH:mm');

  return showDialog<BookedChoice>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppTheme.dialogBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(title,
          style: const TextStyle(color: Colors.white, fontSize: 18)),
      content: SizedBox(
        width: 360,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final client in clients)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(client.appointment.clientName,
                    style: const TextStyle(color: Colors.white)),
                subtitle: Text(
                  '${when.format(client.appointment.scheduledStart!.toLocal())}'
                  ' · ${client.serviceName}',
                  style: TextStyle(color: Colors.grey[400], fontSize: 13),
                ),
                trailing: IconButton(
                  tooltip: 'Chamar no WhatsApp',
                  icon: const Icon(Icons.chat, color: AppTheme.successGreen),
                  onPressed: () => launchUrl(client.whatsAppUri,
                      mode: LaunchMode.externalApplication),
                ),
              ),
          ],
        ),
      ),
      actionsOverflowDirection: VerticalDirection.down,
      actions: [
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Colors.white38),
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Voltar'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(ctx, BookedChoice.keep),
          child: Text(keepLabel),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
          onPressed: () => Navigator.pop(ctx, BookedChoice.goToAgenda),
          child: const Text('Não vou poder atender'),
        ),
      ],
    ),
  );
}
