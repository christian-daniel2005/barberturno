import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../../../firebase_options.dart';
import '../models/barber_model.dart';
import '../../../../features/auth/data/models/user_model.dart';
import '../../../../core/constants/app_constants.dart';

class BarberException implements Exception {
  final String message;
  BarberException(this.message);
}

class BarberRepository {
  final FirebaseFirestore _firestore;
  static const String _adminCreatorAppName = 'barber_turno_admin_creator';

  BarberRepository(this._firestore);

  CollectionReference get _barbers =>
      _firestore.collection(AppConstants.barbersCollection);
  CollectionReference get _users =>
      _firestore.collection(AppConstants.usersCollection);

  Stream<List<BarberModel>> watchBarbers({bool onlyActive = false}) {
    // Filtro de igualdad únicamente; el orden se hace en el cliente
    // para no requerir un índice compuesto en Firestore.
    Query query = _barbers;
    if (onlyActive) {
      query = query.where('isActive', isEqualTo: true);
    }
    return query.snapshots().map((snap) {
      final list = snap.docs.map((d) => BarberModel.fromFirestore(d)).toList();
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  /// Crea una cuenta de usuario y la registra como barbero.
  ///
  /// Flujo:
  /// 1. Crea la cuenta de Firebase Auth en una app secundaria para no tocar
  ///    la sesión del admin actual.
  /// 2. Guarda el perfil base en /users como cliente.
  /// 3. Desde la app principal, el admin actualiza el rol a barber y crea
  ///    el documento visible en /barbers.
  Future<void> createBarberAccount({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String specialty,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPhone = _normalizePhone(phone);
    final creatorApp = await _getOrCreateCreatorApp();
    final secondaryAuth = FirebaseAuth.instanceFor(app: creatorApp);
    final secondaryFirestore = FirebaseFirestore.instanceFor(app: creatorApp);

    try {
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );

      final uid = credential.user!.uid;

      // La app secundaria escribe el documento base como cliente, porque
      // el rol barber se asigna luego desde la sesión admin principal.
      final baseUser = UserModel(
        uid: uid,
        email: normalizedEmail,
        fullName: fullName.trim(),
        phone: normalizedPhone,
        role: AppConstants.roleClient,
        createdAt: DateTime.now(),
      );

      await secondaryFirestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .set(baseUser.toFirestore());

      // Ya en la app principal, el admin promueve el usuario y crea el
      // perfil visible en la colección de barberos.
      final barberUser = UserModel(
        uid: uid,
        email: normalizedEmail,
        fullName: fullName.trim(),
        phone: normalizedPhone,
        role: AppConstants.roleBarber,
        createdAt: DateTime.now(),
      );

      await _firestore.collection(AppConstants.usersCollection).doc(uid).update(
            {
              'role': AppConstants.roleBarber,
              'fullName': fullName.trim(),
              'phone': normalizedPhone,
            },
          );
      await _barbers.doc(uid).set(
            BarberModel(
              id: uid,
              name: barberUser.fullName,
              email: normalizedEmail,
              phone: normalizedPhone,
              specialty: specialty.trim(),
            ).toFirestore(),
          );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw BarberException(
          'Ese correo ya está en uso. Usa una cuenta nueva o revisa si ya existe.',
        );
      }
      throw BarberException(
        e.message ?? 'No se pudo crear la cuenta del barbero.',
      );
    } on FirebaseException catch (e) {
      throw BarberException(e.message ?? 'No se pudo crear el barbero.');
    } catch (_) {
      throw BarberException('No se pudo crear el barbero.');
    } finally {
      await secondaryAuth.signOut();
    }
  }

  Future<void> updateBarber(BarberModel barber) {
    return _firestore.runTransaction((transaction) async {
      final userRef =
          _firestore.collection(AppConstants.usersCollection).doc(barber.id);
      final barberRef = _barbers.doc(barber.id);

      transaction.set(
        userRef,
        {
          'fullName': barber.name.trim(),
          'phone': _normalizePhone(barber.phone),
          'role': AppConstants.roleBarber,
        },
        SetOptions(merge: true),
      );
      transaction.set(
        barberRef,
        {
          'name': barber.name.trim(),
          'email': barber.email.trim().toLowerCase(),
          'phone': _normalizePhone(barber.phone),
          'specialty': barber.specialty.trim(),
          'photoUrl': barber.photoUrl,
          'isActive': barber.isActive,
        },
        SetOptions(merge: true),
      );
    });
  }

  Future<void> toggleActive(String id, bool isActive) {
    return _barbers.doc(id).update({'isActive': isActive});
  }

  /// Quita el rol de barbero: elimina su perfil y lo devuelve a cliente.
  Future<void> removeBarber(String id) async {
    await _barbers.doc(id).delete();
    await _users.doc(id).update({'role': AppConstants.roleClient});
  }

  Future<FirebaseApp> _getOrCreateCreatorApp() async {
    try {
      return Firebase.app(_adminCreatorAppName);
    } on FirebaseException {
      return Firebase.initializeApp(
        name: _adminCreatorAppName,
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  }

  String _normalizePhone(String phone) {
    final digitsOnly = phone.replaceAll(RegExp(r'\D'), '');
    if (!RegExp(r'^\d{9}$').hasMatch(digitsOnly)) {
      throw BarberException('El teléfono debe tener exactamente 9 dígitos.');
    }
    return digitsOnly;
  }
}
