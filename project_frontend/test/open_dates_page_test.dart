import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:zanin_detailer/core/error/failures.dart';
import 'package:zanin_detailer/core/models/open_date.dart';
import 'package:zanin_detailer/di/injection_container.dart' as di;
import 'package:zanin_detailer/features/admin_panel/data/models/admin_appointment_model.dart';
import 'package:zanin_detailer/features/admin_panel/data/models/admin_service_model.dart';
import 'package:zanin_detailer/features/admin_panel/domain/repositories/i_admin_repository.dart';
import 'package:zanin_detailer/features/admin_panel/presentation/pages/admin_open_dates_page.dart';
import 'package:zanin_detailer/features/admin_panel/presentation/providers/admin_open_dates_provider.dart';

class _FakeRepository implements IAdminRepository {
  _FakeRepository(this.day);

  final DateTime day;
  List<AdminAppointmentModel> appointments = [];
  bool failAppointments = false;
  final closed = <DateTime>[];
  final opened = <(int, int)>[];

  late List<OpenDate> dates = [
    OpenDate(date: day, startHour: 8, endHour: 18)
  ];

  @override
  Future<Either<Failure, List<OpenDate>>> getOpenDates() async => Right(dates);

  @override
  Future<Either<Failure, List<OpenDate>>> openDates(
      List<DateTime> days, int startHour, int endHour) async {
    opened.add((startHour, endHour));
    return Right(dates);
  }

  @override
  Future<Either<Failure, bool>> closeDate(DateTime day) async {
    closed.add(day);
    dates = [];
    return const Right(true);
  }

  @override
  Future<Either<Failure, List<AdminAppointmentModel>>> getTodayAppointments(
          DateTime date) async =>
      failAppointments ? Left(NetworkFailure()) : Right(appointments);

  @override
  Future<Either<Failure, List<AdminServiceModel>>> getServices() async =>
      const Right([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final now = DateTime.now();
  var day = DateTime(now.year, now.month, now.day + 1);
  while (day.weekday == DateTime.saturday) {
    day = DateTime(day.year, day.month, day.day + 1);
  }

  late _FakeRepository repository;
  DateTime? returnedDay;

  AdminAppointmentModel client(String name, int hour,
          {String status = 'pending'}) =>
      AdminAppointmentModel(
        id: name,
        vehicle: 'Carro',
        licensePlate: 'AAA0A00',
        clientName: name,
        phone: '44999999999',
        serviceId: 1,
        serviceLabel: 'Lavagem',
        status: status,
        scheduledStart: DateTime(day.year, day.month, day.day, hour),
      );

  setUpAll(() => initializeDateFormatting('pt_BR', null));

  setUp(() async {
    repository = _FakeRepository(day);
    returnedDay = null;
    await di.sl.reset();
    di.sl.registerFactory(
        () => AdminOpenDatesProvider(repository: repository));
  });

  Future<void> openPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => TextButton(
          onPressed: () async =>
              returnedDay = await context.push<DateTime>('/datas'),
          child: const Text('abrir'),
        ),
      ),
      GoRoute(path: '/datas', builder: (_, __) => const AdminOpenDatesPage()),
    ]);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapCloseDay(WidgetTester tester) async {
    await tap(tester, find.text('${day.day}').first);
    await tap(tester, find.text('Fechar dia'));
  }

  testWidgets('dia sem cliente fecha direto', (tester) async {
    repository.appointments = [client('Cancelado', 9, status: 'cancelled')];
    await openPage(tester);
    await tapCloseDay(tester);

    expect(repository.closed, [day]);
    expect(find.text('Cancelado'), findsNothing);
  });

  testWidgets('com cliente, voltar não altera nada', (tester) async {
    repository.appointments = [client('Maria', 9)];
    await openPage(tester);
    await tapCloseDay(tester);

    expect(find.text('Você tem 1 cliente neste dia'), findsOneWidget);
    expect(find.text('Maria'), findsOneWidget);
    await tap(tester, find.text('Voltar'));
    expect(repository.closed, isEmpty);
  });

  testWidgets('fechar só para novos mantém a tela', (tester) async {
    repository.appointments = [client('Maria', 9)];
    await openPage(tester);
    await tapCloseDay(tester);
    await tap(tester, find.text('Fechar só para novos'));

    expect(repository.closed, [day]);
    expect(find.text('Datas de Atendimento'), findsOneWidget);
  });

  testWidgets('não vou poder atender fecha e volta com o dia', (tester) async {
    repository.appointments = [client('Maria', 9)];
    await openPage(tester);
    await tapCloseDay(tester);
    await tap(tester, find.text('Não vou poder atender'));

    expect(repository.closed, [day]);
    expect(returnedDay, day);
  });

  testWidgets('sem conseguir consultar, não fecha', (tester) async {
    repository.failAppointments = true;
    await openPage(tester);
    await tapCloseDay(tester);

    expect(repository.closed, isEmpty);
    expect(find.textContaining('Nada foi alterado'), findsOneWidget);
  });

  testWidgets('mudar horário avisa só quem fica de fora', (tester) async {
    repository.appointments = [client('Cedo', 9), client('Tarde', 15)];
    await openPage(tester);
    await tap(tester, find.text('${day.day}').first);
    await tap(tester, find.text('Mudar horário'));
    await tap(tester, find.text('8h').last);
    await tap(tester, find.text('13h').last);
    await tap(tester, find.text('Liberar 1 dia'));

    expect(find.text('1 cliente fica fora do novo horário'), findsOneWidget);
    expect(find.text('Cedo'), findsOneWidget);
    expect(find.text('Tarde'), findsNothing);
    await tap(tester, find.text('Mudar só para novos'));
    expect(repository.opened, [(13, 18)]);
  });
}
