# BarberTurno - Contexto del Proyecto

## Descripcion
App movil de gestion de citas para barberias independientes. Permite a clientes reservar citas, a barberos administrar su agenda y a administradores gestionar el negocio.

## Stack Tecnologico
- **Framework**: Flutter 3.x (Dart)
- **Base de datos**: Cloud Firestore (Firebase)
- **Autenticacion**: Firebase Authentication (email/password)
- **Notificaciones**: actualizaciones in-app con Firestore streams (push/FCM pendiente)
- **State Management**: flutter_bloc (patron BLoC)
- **Navegacion**: go_router
- **Inyeccion de dependencias**: get_it
- **Arquitectura**: Clean Architecture (data/domain/presentation por feature)

## Estructura del Proyecto
```
lib/
  main.dart
  config/          → app_router.dart, app_theme.dart
  core/
    constants/     → app_constants.dart (colecciones, roles, estados)
    errors/        → manejo de errores
    utils/         → utilidades comunes
    widgets/       → widgets reutilizables
  features/
    auth/          → registro, login (Firebase Auth)
    appointments/  → reservas, cancelaciones, lista de citas
    barber/        → agenda del barbero, confirmar/rechazar citas
    admin/         → CRUD servicios/barberos, dashboard, ingresos
    services/      → catalogo de servicios
    home/          → pantalla principal segun rol
  injection/       → configuracion de get_it
```

## Convenciones de Codigo
- Nombrar archivos en snake_case: `user_model.dart`, `login_page.dart`
- Clases en PascalCase: `UserModel`, `LoginPage`
- Cada feature sigue Clean Architecture:
  - `data/datasources/` → conexion con Firebase
  - `data/models/` → modelos con serialization Firestore
  - `data/repositories/` → implementacion de repositorios
  - `domain/entities/` → entidades puras (sin dependencias)
  - `domain/repositories/` → interfaces abstractas
  - `domain/usecases/` → logica de negocio
  - `presentation/bloc/` → BLoC con estados y eventos
  - `presentation/pages/` → pantallas
  - `presentation/widgets/` → widgets especificos del feature

## Modelos de Datos (Firestore)
- **users**: uid, email, fullName, phone, role (client|barber|admin), photoUrl, createdAt, isActive
- **services**: name, description, price, durationMinutes, imageUrl, isActive
- **appointments**: clientId, clientName, barberId, barberName, serviceId, serviceName, servicePrice, dateTime, durationMinutes, status (pending|confirmed|rejected|completed|cancelled), notes, createdAt
- **schedules**: barberId, dayOfWeek, openTime, closeTime, blockedSlots, isAvailable

## Reglas de Seguridad
Las reglas estan en `firestore.rules`. Resumen:
- Usuarios autenticados leen perfiles y servicios
- Solo el propio usuario edita su perfil
- Clientes crean citas, barberos confirman/rechazan, admins ven todo
- Solo admins gestionan servicios y barberos

## MVP v1 (Version actual) - Especificacion completa
Objetivo: resolver la gestion informal de citas en barberias independientes. Cada modulo tiene exactamente 5 funciones.

### Modulo Cliente
1. Registro e inicio de sesion        [HECHO]
2. Visualizacion de servicios          [HECHO]
3. Seleccion de barbero                [HECHO]
4. Reserva de cita                     [HECHO]
5. Consulta y cancelacion de citas     [HECHO]

### Modulo Barbero
1. Visualizacion de agenda diaria      [HECHO]
2. Confirmacion de citas               [HECHO]
3. Rechazo de citas                    [HECHO]
4. Bloqueo de horarios no disponibles  [HECHO]
5. Marcado de clientes atendidos       [HECHO]

### Modulo Administrador
1. Gestion de servicios (CRUD)         [HECHO]
2. Gestion de barberos (CRUD)          [HECHO]
3. Visualizacion de citas programadas  [HECHO]
4. Configuracion de horarios generales [HECHO]
5. Consulta basica de ingresos diarios [HECHO]

### Funcionalidades del Sistema
1. Autenticacion de usuarios           [HECHO]
2. Gestion de reservas                 [HECHO]
3. Motor de disponibilidad de horarios [HECHO - availability_engine.dart]
4. Notificaciones de confirmacion      [HECHO - in-app en tiempo real; push/FCM pendiente]
5. Base de datos centralizada          [HECHO - Firestore]

### Decision tecnica: notificaciones (V1)
Las "notificaciones de confirmacion" de la V1 se resuelven con actualizacion
en tiempo real dentro de la app (Firestore streams): al reservar se muestra
aviso de exito y el estado de la cita cambia solo (Pendiente -> Confirmada)
en "Mis citas". No se usan notificaciones push/FCM en esta version; la
confirmacion del estado se refleja por streams de Firestore sin depender de
servicios externos de mensajeria. Los recordatorios automaticos y
notificaciones externas siguen siendo una fase posterior.

### MVP v1: COMPLETO (20/20 funciones, notificaciones in-app en tiempo real)

### MVP v2: COMPLETO (4/4 funciones)
1. Historial de Clientes (pestaña historial, filtro por mes y resumen de consumo) [HECHO]
2. Sistema de Puntos / Fidelización (otorgamiento automático, tarjeta dorada, catálogo y movimientos) [HECHO]
3. Reportes Avanzados (ingresos por día con BarChart y servicios demandados con PieChart) [HECHO]
4. Estadísticas de Atención de Barberos (efectividad %, ingresos por barbero) [HECHO]

### MVP v3: COMPLETO (4/4 módulos)
1. Múltiples Sucursales (CRUD de sedes por Admin, selección por Cliente al reservar) [HECHO]
2. Promociones y Cupones de Descuento (CRUD de cupones, validación y aplicación de descuentos en la reserva) [HECHO]
3. Motor de Inteligencia de Negocio (Recomendaciones basadas en patrones de uso y Smart Insights calculados desde Firestore) [HECHO]
4. Integración de Descuentos Dinámicos en la Reserva [HECHO]

## Notas
- El proyecto se desplegara en Google Play Store (produccion real, no solo academico)
- Equipo de 1-2 personas
- Priorizar seguridad y buenas practicas
- Usar Firestore Security Rules siempre
# Estado real para defensa

- El sistema sí cubre el flujo principal de cliente, barbero y admin.
- La fidelidad sí está visible en la UI, pero el canje/redención automática todavía no está cerrada como un circuito transaccional completo.
- Los reportes y la inteligencia de negocio son operativos/descriptivos; no conviene venderlos como BI avanzado completo.
- Las notificaciones push/FCM no están implementadas como capa real; la app trabaja con estado/streams de Firestore.
- Para la exposición, la forma más segura de describir el proyecto es: "MVP funcional con módulos avanzados parciales".
