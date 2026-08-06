import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:barber_turno/features/auth/presentation/pages/login_page.dart';
import 'package:barber_turno/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:barber_turno/features/auth/presentation/bloc/auth_state.dart';
import 'package:barber_turno/features/auth/presentation/bloc/auth_event.dart';

// Mocks
class MockAuthBloc extends Mock implements AuthBloc {}

void main() {
  late MockAuthBloc mockAuthBloc;

  setUpAll(() {
    registerFallbackValue(LoginRequested(email: '', password: ''));
  });

  setUp(() {
    mockAuthBloc = MockAuthBloc();
    // Definimos el estado inicial por defecto
    when(() => mockAuthBloc.state).thenReturn(AuthInitial());
    // Stub para el stream del BLoC
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      home: BlocProvider<AuthBloc>.value(
        value: mockAuthBloc,
        child: const LoginPage(),
      ),
    );
  }

  group('LoginPage Widget Tests', () {
    testWidgets('Debe mostrar elementos de UI básicos', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest());

      expect(find.text('Iniciar sesión'), findsOneWidget);
      expect(find.text('Correo electrónico'), findsOneWidget);
      expect(find.text('Contraseña'), findsOneWidget);
      expect(find.text('Ingresar'), findsOneWidget);
    });

    testWidgets('Muestra error si los campos están vacíos al presionar Ingresar', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest());

      // Presionar el botón de ingresar directamente
      await tester.tap(find.text('Ingresar'));
      await tester.pump();

      // Debería mostrar validaciones
      expect(find.text('Ingresa tu correo'), findsOneWidget);
      expect(find.text('Ingresa tu contraseña'), findsOneWidget);
    });

    testWidgets('Envia evento LoginRequested si los campos son válidos', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest());

      // Ingresar datos
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Correo electrónico'),
        'test@test.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contraseña'),
        'password123',
      );

      // Presionar ingresar
      await tester.tap(find.text('Ingresar'));
      await tester.pump();

      // Verifica que se agregó el evento al Bloc
      verify(() => mockAuthBloc.add(
            any(that: isA<LoginRequested>()),
          )).called(1);
    });

    testWidgets('Muestra indicador de carga cuando el estado es AuthLoading', (WidgetTester tester) async {
      when(() => mockAuthBloc.state).thenReturn(AuthLoading());
      when(() => mockAuthBloc.stream).thenAnswer((_) => Stream.value(AuthLoading()));
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Ingresar'), findsNothing);
    });
  });
}
