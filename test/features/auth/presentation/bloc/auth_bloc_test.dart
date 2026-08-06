import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:barber_turno/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:barber_turno/features/auth/presentation/bloc/auth_event.dart';
import 'package:barber_turno/features/auth/presentation/bloc/auth_state.dart';
import 'package:barber_turno/features/auth/domain/usecases/login_usecase.dart';
import 'package:barber_turno/features/auth/domain/usecases/register_usecase.dart';
import 'package:barber_turno/features/auth/domain/usecases/logout_usecase.dart';
import 'package:barber_turno/features/auth/domain/repositories/auth_repository.dart';
import 'package:barber_turno/features/auth/domain/entities/user_entity.dart';

class MockLoginUseCase extends Mock implements LoginUseCase {}
class MockRegisterUseCase extends Mock implements RegisterUseCase {}
class MockLogoutUseCase extends Mock implements LogoutUseCase {}
class MockAuthRepository extends Mock implements AuthRepository {}
class MockFirebaseAuthException extends Mock implements FirebaseAuthException {
  @override
  final String code;
  MockFirebaseAuthException(this.code);
}

void main() {
  late AuthBloc authBloc;
  late MockLoginUseCase mockLoginUseCase;
  late MockRegisterUseCase mockRegisterUseCase;
  late MockLogoutUseCase mockLogoutUseCase;
  late MockAuthRepository mockAuthRepository;

  final tUserModel = UserEntity(
    uid: '123',
    email: 'test@test.com',
    fullName: 'Test User',
    phone: '123456789',
    role: 'client',
    createdAt: DateTime.now(),
    isActive: true,
  );

  setUp(() {
    mockLoginUseCase = MockLoginUseCase();
    mockRegisterUseCase = MockRegisterUseCase();
    mockLogoutUseCase = MockLogoutUseCase();
    mockAuthRepository = MockAuthRepository();

    authBloc = AuthBloc(
      loginUseCase: mockLoginUseCase,
      registerUseCase: mockRegisterUseCase,
      logoutUseCase: mockLogoutUseCase,
      authRepository: mockAuthRepository,
    );
  });

  tearDown(() {
    authBloc.close();
  });

  group('AuthBloc - LoginRequested', () {
    const tEmail = 'test@test.com';
    const tPassword = 'password123';

    blocTest<AuthBloc, AuthState>(
      'debe emitir [AuthLoading, AuthAuthenticated] cuando el login es exitoso',
      build: () {
        when(() => mockLoginUseCase(tEmail, tPassword))
            .thenAnswer((_) async => tUserModel);
        return authBloc;
      },
      act: (bloc) => bloc.add(LoginRequested(email: tEmail, password: tPassword)),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthAuthenticated>().having((state) => state.user.uid, 'uid', tUserModel.uid),
      ],
      verify: (_) {
        verify(() => mockLoginUseCase(tEmail, tPassword)).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'debe emitir [AuthLoading, AuthError] cuando firebase lanza excepción',
      build: () {
        when(() => mockLoginUseCase(tEmail, tPassword))
            .thenThrow(MockFirebaseAuthException('wrong-password'));
        return authBloc;
      },
      act: (bloc) => bloc.add(LoginRequested(email: tEmail, password: tPassword)),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthError>().having((state) => state.message, 'message', 'Contraseña incorrecta.'),
      ],
    );
  });
}
