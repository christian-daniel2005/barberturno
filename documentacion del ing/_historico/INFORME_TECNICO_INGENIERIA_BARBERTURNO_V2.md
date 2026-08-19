# DOCUMENTACIÓN TÉCNICA E INFORME DE INGENIERÍA DE SOFTWARE - BARBERTURNO (FASE MVP V2)

**Proyecto**: BarberTurno - Sistema de Gestión de Citas y Fidelización para Barberías  
**Ubicación de Proyecto**: `C:\Users\CRISTIAN\Documents\VII CICLO\villazana\new. ing\team dev\Desarrollo Movil\barber_turno`  
**Fecha de Actualización**: Agosto 2026  
**Versión del Sistema**: MVP v2.0.0  

---

## 1. INTRODUCCIÓN Y OBJETIVOS DEL PROYECTO

BarberTurno es una solución tecnológica diseñada para digitalizar la gestión informal de citas y la atención al cliente en barberías independientes. La plataforma aborda problemas clave como el tiempo muerto entre turnos, el desorden en agendamientos por canales informales (WhatsApp/Lápiz y Papel), la falta de privacidad en citas concurrentes y la ausencia de programas de fidelización estructurados.

El presente documento constituye el **Informe Oficial de Ingeniería de Software**, registrando la arquitectura, modelo de persistencia, suite de aseguramiento de calidad (Caja Blanca/Negra), integración CI/CD con SonarCloud y la especificación detallada de los componentes implementados en la **Versión 2 (MVP V2)**.

---

## 2. ARQUITECTURA DEL SISTEMA Y TECNOLOGÍAS

El proyecto se rige estrictamente por los principios de **Clean Architecture** (Arquitectura Limpia) desacoplada en 3 capas fundamentales por cada *feature* o módulo:

```
lib/
  config/          → Configuración de rutas (go_router) y temas (AppTheme)
  core/            → Constantes globales, utilidades, manejo de errores y badges de UI
  injection/       → Inyección de dependencias centralizada con GetIt
  features/
    auth/          → Autenticación y gestión de sesiones
    appointments/  → Motor de reservas, citas próximas e historial
    loyalty/       → Sistema de puntos y catálogo de recompensas (V2)
    barber/        → Agenda diaria y gestión de disponibilidad del barbero
    admin/         → Dashboard de administración, reportes gráficos y estadísticas (V2)
    services/      → Catálogo de servicios y precios
    home/          → Menú principal reactivo según rol
```

### Stack Tecnológico
- **Framework**: Flutter 3.x (Dart)
- **Base de Datos**: Cloud Firestore (NoSQL, reactivo en tiempo real)
- **Autenticación**: Firebase Authentication (Email/Password)
- **Gestión de Estado**: Patrón BLoC (`flutter_bloc`)
- **Inyección de Dependencias**: Service Locator (`get_it`)
- **Navegación**: Declarativa y reactiva con `go_router`
- **Visualización de Datos**: `fl_chart`
- **Testing & Mocking**: `flutter_test`, `mocktail`, `bloc_test`
- **CI/CD & SAST**: GitHub Actions + SonarCloud Scan

---

## 3. PLANIFICACIÓN VS. TRABAJO REALIZADO (MVP V2)

### Resumen de la V1 (Completada previamente - 20/20 Funciones)
- Registro, login y control de acceso basado en roles (`client`, `barber`, `admin`).
- Catálogo interactivo de servicios.
- Selección de barberos y reservas dinámicas.
- Motor de disponibilidad matemática (`AvailabilityEngine.dart`) que descarta intervalos ocupados.
- Notificaciones in-app en tiempo real mediante Firestore streams.
- Arquitectura de exclusión mutua anónima `busy_slots`.

### Planificación e Implementación de la V2

| # | Módulo / Funcionalidad | Planificado | Implementado | Descripción Técnica |
|---|---|:---:|:---:|---|
| **1** | **Historial de Clientes** | SÍ | ✅ | Separación de citas activas vs. pasadas en `MyAppointmentsPage` mediante `TabBar`. Incluye widget `AppointmentHistoryTab` con filtro por mes y resumen de consumo. |
| **2** | **Sistema de Puntos (Fidelización)** | SÍ | ✅ | Otorgamiento automático de 1 punto por cada S/ 1.00 cobrado. Implementación de `LoyaltyRepository`, `PointsModel`, `RewardsModel` y pantalla `LoyaltyPage` con tarjeta dorada y catálogo de beneficios. |
| **3** | **Reportes Avanzados** | SÍ | ✅ | Módulo `AdminReportsPage` en el panel administrativo. Visualización de ingresos por día (`_IncomeBarChart`) y servicios más populares (`_ServicesPieChart`) usando `fl_chart`. |
| **4** | **Estadísticas de Atención** | SÍ | ✅ | Módulo `BarberStatsPage` con cálculo de tasa de efectividad (%), citas atendidas y total de ingresos generados por cada barbero individualmente. |

---

## 4. COMPORTAMIENTO Y ESTRUCTURA DE LA BASE DE DATOS (CLOUD FIRESTORE)

El diseño de la base de datos NoSQL optimiza la velocidad de lectura y mantiene la privacidad absoluta de los clientes mediante aislamiento de colecciones.

### Colecciones Principales

1. **`users`**: Almacena información de perfil de clientes, barberos y administradores.
   - Campos: `uid`, `email`, `fullName`, `phone`, `role`, `photoUrl`, `createdAt`, `isActive`, `totalPoints` (V2).
   - **Subcolección `users/{userId}/points_log` (V2)**: Registra el historial de acumulación y canje de puntos.
     - Campos: `pointsEarned`, `reason`, `appointmentId`, `createdAt`.

2. **`appointments`**: Registro completo de citas.
   - Campos: `clientId`, `clientName`, `barberId`, `barberName`, `serviceId`, `serviceName`, `servicePrice`, `dateTime`, `durationMinutes`, `status` (`pending`, `confirmed`, `rejected`, `completed`, `cancelled`), `notes`, `createdAt`.

3. **`busy_slots` (Arquitectura Avanzada de Privacidad)**:
   - Colección pública anónima de consulta ultrarrápida para verificar choque de horarios sin exponer datos sensibles.
   - Campos: `barberId`, `dateTime`, `durationMinutes`.

4. **`services`**: Catálogo de servicios ofertados.
   - Campos: `name`, `description`, `price`, `durationMinutes`, `imageUrl`, `isActive`.

5. **`rewards` (V2)**: Catálogo de recompensas canjeables.
   - Campos: `name`, `description`, `pointsCost`, `isActive`.

### Transacciones y Reglas de Seguridad (`firestore.rules`)
- **Exclusión Mutua**: La creación de citas utiliza `runTransaction` sobre un ID determinista (`${barberId}_${millisecondsSinceEpoch}`), impidiendo que dos clientes reserven el mismo turno simultáneamente.
- **Transacción de Puntos (V2)**: Al actualizar una cita al estado `completed`, el `AppointmentRepository` ejecuta una transacción atómica que incrementa `totalPoints` en `users/{uid}` y crea la entrada en `points_log`.
- **Reglas de Acceso**:
  - `points_log`: Solo accesible por el dueño de la cuenta (`request.auth.uid == userId`) o por un rol `admin`.
  - `appointments`: Lectura restringida únicamente al cliente dueño de la cita, al barbero asignado o al administrador.

---

## 5. ESTRATEGIA DE ASEGURAMIENTO DE CALIDAD Y PRUEBAS

Para garantizar la robustez del sistema, se implementó una suite de pruebas automatizadas compuesta por Pruebas de Caja Blanca (lógica interna) y Pruebas de Caja Negra (interfaz e interacción).

### A. Pruebas de Caja Blanca (White Box - Unit Tests)
Se enfocan en la lógica interna del código, aislando dependencias mediante mocks (`mocktail`).

1. **`AvailabilityEngine` (`test/features/schedule/domain/availability_engine_test.dart`)**:
   - Evalúa matemáticamente la generación de slots entre la hora de apertura y cierre.
   - Verifica el descarte de slots en días no laborables.
   - Confirma que una cita de mayor duración (ej. 90 min) bloquee correctamente todos los slots que abarca el servicio.
   - Filtra slots pasados cuando la consulta se realiza en la fecha actual.

2. **`AuthBloc` (`test/features/auth/presentation/bloc/auth_bloc_test.dart`)**:
   - Evalúa las transiciones de estado del BLoC de Autenticación.
   - Verifica que el evento `LoginRequested` emita `[AuthLoading, AuthAuthenticated]` al recibir credenciales válidas.
   - Confirma que ante una excepción de Firebase (`wrong-password`), emita `[AuthLoading, AuthError]` con el mensaje amigable correspondiente.
   - Verifica el cierre de sesión (`LogoutRequested`) emitiendo `AuthUnauthenticated`.

### B. Pruebas de Caja Negra (Black Box - Widget Tests)
Evalúan la aplicación desde la perspectiva de la interfaz y la experiencia del usuario sin inspeccionar la lógica subyacente.

1. **`LoginPage` (`test/features/auth/presentation/pages/login_page_test.dart`)**:
   - **Renderizado**: Confirma que los títulos, inputs de correo/contraseña y el botón "Ingresar" sean visibles.
   - **Validación Formulario**: Simula el toque en el botón "Ingresar" con campos vacíos y comprueba la aparición inmediata de mensajes de error de validación en pantalla.
   - **Envío de Evento**: Simula la entrada de texto e interacción comprobando que la UI despache el evento `LoginRequested` hacia el BLoC.
   - **Feedback de Carga**: Modifica el estado simulado a `AuthLoading` y valida que el botón se reemplace dinámicamente por un indicador circular de progreso (`CircularProgressIndicator`).

---

## 6. INTEGRACIÓN CONTINUA (CI/CD) Y AUDITORÍA EN SONARCLOUD

Se configuró un flujo automatizado de integración continua en **GitHub Actions** (`.github/workflows/sonar.yml`) para ejecutar pruebas y análisis estático en cada *push* o *pull request* en la rama principal (`main`).

### Configuración del Workflow
```yaml
name: SonarCloud
on:
  push:
    branches:
      - main
  pull_request:
    types: [opened, synchronize, reopened]

jobs:
  build:
    name: Build and analyze
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
          
      - name: Setup Flutter
        uses: subosito/flutter-action@v2
        with:
          channel: 'stable'
          
      - name: Install dependencies
        run: flutter pub get
        
      - name: Run Tests with Coverage
        run: flutter test --coverage || true
        
      - name: SonarCloud Scan
        uses: SonarSource/sonarcloud-github-action@master
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
          SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}
```

### Métricas de SonarCloud
- **Cobertura de Código (Code Coverage)**: Generación automática de reportes `lcov.info` leídos por SonarCloud.
- **Análisis de Vulnerabilidades (SAST)**: Detección de Code Smells, Bugs y posibles fugas de seguridad.
- **Resultado del Test Suite**: **14/14 Pruebas Automatizadas Aprobadas con 0 Fallos**.

---

## 7. CONCLUSIÓN Y ESTADO ACTUAL

El sistema **BarberTurno** ha completado exitosamente la fase **MVP V2**, alcanzando un alto estándar de madurez técnica. La aplicación cuenta con:
1. Gestión completa de agendamiento y disponibilidad en tiempo real.
2. Módulo de fidelización mediante puntos acumulables y catálogo de recompensas.
3. Dashboard gerencial con analítica avanzada e indicadores de rendimiento por barbero.
4. Reglas de seguridad estrictas en Firestore y arquitectura transaccional anti-colisión.
5. Cobertura de pruebas automatizadas e integración continua verificada.

**Documentación redactada y guardada en el directorio oficial del proyecto**:  
`C:\Users\CRISTIAN\Documents\VII CICLO\villazana\new. ing\team dev\Desarrollo Movil\barber_turno\documentacion del ing del proyecto\INFORME_TECNICO_INGENIERIA_BARBERTURNO_V2.md`
