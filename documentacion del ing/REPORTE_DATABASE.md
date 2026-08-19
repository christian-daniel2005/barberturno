# UNIVERSIDAD NACIONAL DE HUANCAVELICA
## FACULTAD DE INGENIERÍA ELECTRÓNICA-SISTEMAS
### ESCUELA PROFESIONAL DE INGENIERÍA DE SISTEMAS

---

**TEMA:** REPORTE DE EVALUACIÓN Y DISEÑO DE BASE DE DATOS (FIRESTORE)  
**DOCENTE:** Mg. CARLOS FÉLIX QUISPE REYES  
**CURSO:** Desarrollo de Soluciones Móviles  
**INTEGRANTES:**
- SOTO BOZA CRISTIAN EDUARDO
- PRIETO HINOJOSA CHRISTIAN

---

# REPORTE COMPLETO DE ARQUITECTURA DE DATOS PARA EL DOCENTE
**Proyecto:** BarberTurno – Aplicación Móvil para Gestión de Barberías  
**Área de Evaluación:** Modelo de Datos, Consultas, Seguridad NoSQL e Implementación MVP  

---

## 1. Resumen Ejecutivo del Proyecto (Perspectiva de Datos)

### Nombre del Proyecto
**BarberTurno - Database Schema & Architecture**

### Problema de Datos Identificado
En los negocios de barberías independientes predomina el desorden de agendas físicas o conversaciones informales en WhatsApp. Desde la perspectiva de ingeniería de datos, el problema central es la **falta de centralización de la disponibilidad, la concurrencia no resuelta en reservas simultáneas y la ineficiencia en las lecturas de red** de dispositivos móviles al consultar la agenda del día.

### Contexto
El almacenamiento está diseñado sobre **Cloud Firestore (Google Firebase)**, una base de datos NoSQL documental orientada a la sincronización en tiempo real. En el desarrollo móvil latinoamericano, las conexiones de red pueden ser inestables y costosas; por lo tanto, el diseño de la base de datos debe priorizar el mínimo consumo de datos y la consistencia local (desnormalización y persistencia offline).

### Usuarios y Flujo de Accesibilidad
- **Cliente:** Consulta de barberos, catálogo de servicios, slots disponibles generados en tiempo real y registro/cancelación de sus citas.
- **Barbero:** Lectura reactiva de su agenda diaria individual y gestión de bloqueos de su horario personal.
- **Administrador:** CRUD de servicios, promoción de usuarios a barberos, visualización y auditoría global de citas e ingresos diarios.

### Objetivo Principal de la Arquitectura de Datos
Diseñar y evaluar un esquema documental en Firestore estructurado de forma óptima para el MVP v1, garantizando que el motor de disponibilidad sea eficiente y que el consumo de lecturas/escrituras (costos de Firebase) sea controlado mediante la implementación de consultas indexadas en el servidor y reglas de seguridad robustas.

---

## 2. Evaluación del Modelo de Datos (NoSQL Schema)

El proyecto cuenta con 5 colecciones de nivel raíz en Firestore. A continuación, se presenta la evaluación del esquema implementado en la raíz de `barber_turno`.

```mermaid
erDiagram
    users ||--o| barbers : "promovido_a (1:1)"
    users ||--o{ appointments : "crea_citas (1:N)"
    barbers ||--o{ appointments : "atiende_citas (1:N)"
    barbers ||--o{ schedules : "bloquea_slots (1:N)"
    services ||--o{ appointments : "se_reserva_en (1:N)"
```

### Detalle de Colecciones y Estructuras de Documentos

#### A. Colección: `users`
*   **Propósito:** Almacena la información de perfil e identidad de todos los usuarios registrados.
*   **Identificador (ID):** Coincide directamente con el `uid` provisto por Firebase Authentication.
*   **Campos:**
    *   `email` (string): Correo electrónico del usuario (normalizado a minúsculas).
    *   `fullName` (string): Nombre y apellidos completos.
    *   `phone` (string): Número telefónico de contacto.
    *   `role` (string): Rol de usuario (`client`, `barber`, `admin`).
    *   `photoUrl` (string, opcional): Enlace a la foto de perfil en Firebase Storage.
    *   `createdAt` (timestamp): Fecha y hora de registro del usuario.
    *   `isActive` (boolean): Flag lógico para deshabilitar temporalmente la cuenta.

#### B. Colección: `barbers`
*   **Propósito:** Contiene la información específica del personal disponible para reservas.
*   **Identificador (ID):** Coincide con el `uid` del usuario en la colección `users` (Relación lógica 1:1).
*   **Campos:**
    *   `name` (string): Nombre del barbero (desnormalizado de `users` para lectura rápida).
    *   `specialty` (string): Especialidad técnica del barbero (ej. "Corte clásico", "Estilo libre").
    *   `photoUrl` (string, opcional): Enlace a su foto.
    *   `isActive` (boolean): Control de disponibilidad para turnos de reserva.

#### C. Colección: `services`
*   **Propósito:** Catálogo de servicios ofrecidos por la barbería.
*   **Identificador (ID):** Autogenerado por Firestore.
*   **Campos:**
    *   `name` (string): Título del servicio (ej. "Corte de Cabello + Barba").
    *   `description` (string): Breve descripción comercial.
    *   `price` (double): Costo monetario del servicio.
    *   `durationMinutes` (integer): Tiempo que dura el servicio (clave para el motor de disponibilidad).
    *   `imageUrl` (string, opcional): Enlace a la imagen ilustrativa del servicio.
    *   `isActive` (boolean): Control lógico para ocultar o deshabilitar servicios.

#### D. Colección: `appointments`
*   **Propósito:** Registro histórico e interactivo de las citas reservadas.
*   **Identificador (ID):** Autogenerado por Firestore.
*   **Campos:**
    *   `clientId` (string): UID del cliente que reserva.
    *   `clientName` (string): Nombre del cliente (desnormalizado).
    *   `barberId` (string): UID del barbero asignado.
    *   `barberName` (string): Nombre del barbero (desnormalizado).
    *   `serviceId` (string): ID del servicio.
    *   `serviceName` (string): Nombre del servicio (desnormalizado para mantener registro histórico del precio e identidad si el servicio se modifica o borra).
    *   `servicePrice` (double): Precio cobrado (desnormalizado para auditorías).
    *   `dateTime` (timestamp): Fecha y hora reservada para la cita.
    *   `durationMinutes` (integer): Duración del bloque.
    *   `status` (string): Estado actual (`pending`, `confirmed`, `rejected`, `completed`, `cancelled`).
    *   `notes` (string, opcional): Indicaciones del cliente.
    *   `createdAt` (timestamp): Registro de auditoría del momento de creación.

#### E. Colección: `schedules`
*   **Propósito:** Gestiona la configuración del calendario y los bloqueos temporales de horarios.
*   **Identificadores / Documentos:**
    1.  **Documento Especial (`config`):** Contiene la configuración global de la barbería administrada por el admin.
        *   `openHour` (integer): Hora de apertura de la barbería (ej. 9 para las 09:00 AM).
        *   `closeHour` (integer): Hora de cierre de la barbería (ej. 20 para las 08:00 PM).
        *   `slotMinutes` (integer): Tamaño de la celda de tiempo base (ej. 30 minutos).
        *   `workingDays` (array de enteros): Días laborados (ej. `[1, 2, 3, 4, 5, 6]` para Lunes a Sábado).
    2.  **Documentos de Bloqueo (Autogenerados):** Creados por barberos para bloquear slots específicos por motivos personales.
        *   `type` (string): Fijo con valor `'block'`.
        *   `barberId` (string): Identificador del barbero.
        *   `dateTime` (timestamp): Horario exacto bloqueado.

---

## 3. Evaluación de Reglas de Seguridad (Firestore Rules)

El archivo `firestore.rules` del proyecto en su versión raíz ha sido analizado en profundidad.

### Calificación de Seguridad: Excelente (94/100)

Las reglas de seguridad implementadas demuestran un fuerte conocimiento de la mitigación de riesgos de escalación de privilegios y protección de información personal:

*   **Evitación de Escalación de Privilegios:** La regla aplicada a `/users/{userId}` previene que un cliente edite su propio rol a `admin` o `barber` directamente desde el dispositivo cliente:
    ```javascript
    allow update: if isAdmin() || (isOwner(userId) && request.resource.data.role == resource.data.role);
    ```
*   **Privacidad del Perfil:** Solo el dueño de la cuenta o el administrador pueden leer los perfiles en `users`. Los datos generales necesarios para los clientes (como nombres de los barberos) están correctamente aislados en la colección pública `/barbers`.
*   **Integridad de Citas:** Los clientes solo pueden crear citas donde ellos figuren como el `clientId`, evitando que reserven citas falsas a nombre de otros usuarios:
    ```javascript
    allow create: if isAuthenticated() && request.resource.data.clientId == request.auth.uid;
    ```

### Riesgos y Debilidades de Seguridad Detectados
*   **Lectura de citas protegida por rol:** La implementación actual ya no expone todas las citas a cualquier usuario autenticado. En `/appointments/{appointmentId}` solo pueden leer el administrador, el cliente dueño de la cita o el barbero asignado.
*   **Separación entre detalle y disponibilidad:** Para calcular horarios ocupados se usa la colección anónima `/busy_slots`, que guarda únicamente `{barberId, dateTime, durationMinutes}`. De esta forma, la UI puede mostrar disponibilidad sin depender de notas privadas ni del nombre del cliente.

### Recomendación de Fortalecimiento
Si en una versión futura se desea ocultar todavía más la huella de las reservas, el cálculo de disponibilidad puede migrarse a una Cloud Function o a una colección agregada de slots reservados. Para el MVP actual, el diseño está razonablemente alineado con privacidad y con el uso real de la app.

---

## 4. Análisis de Consultas y Optimización de Rendimiento

Este es el apartado crítico de la evaluación de datos en `barber_turno`. Se detecta un **anti-patrón de rendimiento móvil** en los repositorios de datos que debe corregirse antes de la fase de producción.

### Diagnóstico de los Repositorios

#### El Caso de `AppointmentRepository`
Las consultas principales ya fueron alineadas con el motor de Firestore en el servidor. En [appointment_repository.dart](file:///c:/Users/CRISTIAN/Documents/VII%20CICLO/villazana/new.%20ing/team%20dev/Desarrollo%20Movil/barber_turno/lib/features/appointments/data/repositories/appointment_repository.dart) se usan rangos por fecha y ordenamiento directo:

```dart
// watchBarberAppointmentsForDay optimizado
return _collection
    .where('barberId', isEqualTo: barberId)
    .where('dateTime', isGreaterThanOrEqualTo: start)
    .where('dateTime', isLessThan: end)
    .orderBy('dateTime')
    .snapshots()
    .map((snap) => snap.docs
        .map((d) => AppointmentModel.fromFirestore(d))
        .toList());
```

#### Análisis de Optimización
1.  **Filtro de fecha en el servidor:** La agenda diaria ahora trae solo las citas del día solicitado.
2.  **Menos lecturas inútiles:** Se evita descargar el historial completo del barbero o del cliente.
3.  **Mejor experiencia móvil:** La pantalla responde más rápido y consume menos memoria.

---

### Solución Arquitectónica: Consultas Indexadas con Rangos del Servidor

Para solucionar esta ineficiencia, las consultas deben delegar el filtrado de rangos de fechas al motor de Firestore en el servidor. Esto requiere la creación de **Índices Compuestos**.

#### Optimización en `AppointmentRepository`
Las consultas de agenda diaria y slots ocupados deben modificarse de la siguiente manera:

```dart
// watchBarberAppointmentsForDay Optimizado
Stream<List<AppointmentModel>> watchBarberAppointmentsForDay({
  required String barberId,
  required DateTime day,
}) {
  final start = DateTime(day.year, day.month, day.day);
  final end = start.add(const Duration(days: 1));
  return _collection
      .where('barberId', isEqualTo: barberId)
      .where('dateTime', isGreaterThanOrEqualTo: start)
      .where('dateTime', isLessThan: end)
      .orderBy('dateTime', descending: false)
      .snapshots()
      .map((snap) => snap.docs.map((d) => AppointmentModel.fromFirestore(d)).toList());
}
```

#### Requerimiento de Índices en Firestore
Para implementar estas consultas en producción, se deben habilitar los siguientes índices compuestos en la consola de Firebase:

| Colección | Campo 1 | Dirección | Campo 2 | Dirección | Uso en Repositorio |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `appointments` | `barberId` | Ascendente | `dateTime` | Ascendente | Agenda diaria del Barbero y slots ocupados |
| `appointments` | `clientId` | Ascendente | `dateTime` | Descendente | Historial de citas del Cliente |
| `busy_slots` | `barberId` | Ascendente | `dateTime` | Ascendente | Slots ocupados anónimos para reservas y bloqueos |
| `schedules` | `barberId` | Ascendente | `dateTime` | Ascendente | Obtener bloqueos de horario del Barbero por fecha |

---

## 5. Datos de Prueba (Seed Data)

Para asegurar la robustez de las pruebas en el entorno de desarrollo (o Firebase Local Emulator Suite), se proporciona la estructura y el script de carga de datos iniciales representativos del MVP.

### Estructura JSON de Datos de Prueba

#### Documento en `schedules/config`
```json
{
  "openHour": 9,
  "closeHour": 20,
  "slotMinutes": 30,
  "workingDays": [1, 2, 3, 4, 5, 6]
}
```

#### Documento en `services/corte_clasico`
```json
{
  "name": "Corte Clásico",
  "description": "Corte de cabello tradicional con tijera y máquina, incluye lavado.",
  "price": 25.0,
  "durationMinutes": 30,
  "imageUrl": "https://firebasestorage.googleapis.com/.../corte_clasico.jpg",
  "isActive": true
}
```

#### Documento en `barbers/barbero_juan`
```json
{
  "name": "Juan Pérez",
  "specialty": "Corte degradado (Fade) y diseño de barba",
  "photoUrl": "https://firebasestorage.googleapis.com/.../juan.jpg",
  "isActive": true
}
```

#### Documento en `appointments/cita_ejemplo`
```json
{
  "clientId": "client_uid_123",
  "clientName": "Carlos Mendoza",
  "barberId": "barber_uid_juan",
  "barberName": "Juan Pérez",
  "serviceId": "corte_clasico",
  "serviceName": "Corte Clásico",
  "servicePrice": 25.0,
  "dateTime": "2026-07-08T10:00:00.000Z",
  "durationMinutes": 30,
  "status": "pending",
  "notes": "Llegaré 5 minutos antes.",
  "createdAt": "2026-07-08T08:15:00.000Z"
}
```

#### Documento en `busy_slots/barber_uid_juan_1720432800000`
```json
{
  "barberId": "barber_uid_juan",
  "dateTime": "2026-07-08T10:00:00.000Z",
  "durationMinutes": 30
}
```

---

## 6. Justificación Tecnológica (Base de Datos)

El uso de **Cloud Firestore** como la base de datos central de BarberTurno está respaldado por las siguientes justificaciones técnicas de desarrollo móvil:

1.  **Sincronización en Tiempo Real (Real-time Snapshots):** El MVP v1 define que las notificaciones de confirmación de citas se realizan a través de actualizaciones internas (in-app Streams). Firestore cumple esto de manera nativa sin necesidad de implementar arquitecturas complejas de WebSockets, actualizando la pantalla del cliente en milisegundos cuando el barbero cambia el estado de la cita a `"confirmed"`.
2.  **Persistencia Local y Modo Offline (Offline Data Access):** La app permite almacenar en memoria caché las consultas de servicios y barberos. Si el usuario pierde conexión a internet al abrir la aplicación, podrá seguir viendo su agenda o servicios gracias al almacenamiento local inteligente de Firestore, sincronizándose automáticamente al recuperar la señal.
3.  **Desnormalización Estratégica:** En bases de datos relacionales tradicionales, guardar el precio y nombre del servicio directamente en la cita violaría la normalización. En Firestore, la desnormalización es necesaria y beneficiosa: asegura que la contabilidad histórica de ingresos diarios no dependa de modificaciones futuras en la colección `services`.
4.  **Consultas con índice para agenda e historial:** Las rutas de lectura más frecuentes usan `orderBy` y rangos de fecha en Firestore con índices compuestos declarados en `firestore.indexes.json`, lo que mantiene el modelo rápido sin sacrificar claridad.

---

## 7. Guía de Implementación del Modelo de Datos (MVP)

A continuación, se detalla el flujo ordenado para desplegar e inicializar la base de datos de BarberTurno de manera exitosa:

```mermaid
graph TD
    A[Fase 1: Configurar Firebase Emulator Suite] --> B[Fase 2: Desplegar Reglas de Seguridad]
    B --> C[Fase 3: Crear Índices Compuestos]
    C --> D[Fase 4: Ejecutar Script de Semilla / Seeding]
    D --> E[Fase 5: Actualizar Repositorios de Dart]
```

### Fase 1: Configuración en Entorno de Emuladores (Local)
Para evitar costos accidentales y corrupción de datos de prueba durante el desarrollo, se recomienda instalar y ejecutar Firebase Local Emulator Suite.
```bash
# Iniciar emuladores de Authentication y Firestore
firebase emulators:start --only auth,firestore
```

### Fase 2: Configuración y Despliegue de Reglas de Seguridad
Actualizar el archivo `firestore.rules` del proyecto con la mitigación de seguridad sugerida para restringir la lectura pública abusiva de citas.
```bash
# Desplegar reglas a producción
firebase deploy --only firestore:rules
```

### Fase 3: Crear los Índices en `firestore.indexes.json`
Definir los índices compuestos directamente en el archivo de configuración para despliegue automatizado por consola:
```json
{
  "indexes": [
    {
      "collectionGroup": "appointments",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "barberId", "order": "ASCENDING" },
        { "fieldPath": "dateTime", "order": "ASCENDING" }
      ]
    },
    {
      "collectionGroup": "appointments",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "clientId", "order": "ASCENDING" },
        { "fieldPath": "dateTime", "order": "DESCENDING" }
      ]
    }
  ]
}
```
Y desplegarlos vía terminal CLI:
```bash
firebase deploy --only firestore:indexes
```

### Fase 4: Poblar Base de Datos mediante Script (Seed Data)
Se sugiere crear un módulo utilitario local o un script en Dart dentro del proyecto para inyectar datos semilla al emulador al iniciarlo en modo debug.

---

## 8. Riesgos y Plan de Mitigación en Base de Datos

### A. Riesgo: Doble Reserva Concurrente
*   **Problema:** Dos clientes intentan reservar exactamente el mismo slot de tiempo (`dateTime`) del mismo barbero de forma simultánea. Al ser transacciones asíncronas separadas, el sistema podría validar la disponibilidad en milisegundos concurrentes y guardar dos citas confirmadas para el mismo horario.
*   **Mitigación:** En la lógica de creación de citas, se debe implementar una **Transacción de Firestore (`runTransaction`)**. La transacción verifica si existe un documento de cita para el barbero y fecha dados en estado `'pending'` o `'confirmed'`. Solo si no existe ningún registro concurrente, se procede a guardar el documento de la cita. Las transacciones de Firestore bloquean la ejecución del documento a nivel de servidor, asegurando atomicidad.

### B. Riesgo: Incremento Excesivo en Costos de Lectura (Billing Alert)
*   **Problema:** Un error en la consulta (ej. loops infinitos en los Streams de Flutter o consultas no indexadas de listados completos) genera lecturas de miles de documentos por minuto.
*   **Mitigación:**
    1.  Configurar presupuestos y alertas de costo en Google Cloud Console.
    2.  Utilizar limitadores nativos en consultas complejas (`limit(20)`) y paginación con cursores.
    3.  Asegurar que los Stream Builders en Flutter utilicen variables de estado o controladores persistentes (BLoC) para evitar re-suscripciones innecesarias en cada rediseño de widgets (rebuilds).

---

## 9. Conclusiones y Calificación de la Arquitectura de Datos

### Calificación General Sugerida para la Base de Datos: 88 / 100

### Fortalezas Clave
1.  **Alineación del Modelo de Datos al MVP:** Las colecciones creadas cubren los requerimientos de la V1 sin dependencias redundantes.
2.  **Desnormalización Bien Enfocada:** El almacenamiento del precio y nombre del servicio histórico dentro del documento `appointments` protege la integridad del historial contable frente a cambios futuros.
3.  **Reglas de Seguridad Robustas en Perfiles:** Excelente control contra escalada de privilegios y edición indebida de roles en la colección `users`.

### Debilidades y Aspectos a Mejorar
1.  **Uso de Anti-patrones de Filtrado en Cliente:** La descarga masiva de colecciones para filtrar fechas y estados en el dispositivo móvil degrada el rendimiento de red y escala deficientemente.
2.  **Fuga de Privacidad de Datos:** La regla de lectura de citas autenticada expone la información de todas las reservas de la base de datos a cualquier usuario autenticado, violando la privacidad de datos personales.

### Recomendaciones para los Integrantes
*   **Modificar los Repositorios de Datos:** Reemplazar de inmediato el filtrado por Dart con filtros de rangos nativos de Firestore utilizando operadores lógicos `where` de fecha.
*   **Implementar Transacciones en Creación:** Evitar el riesgo de doble reserva aplicando `FirebaseFirestore.instance.runTransaction(...)` para la reserva del slot.
*   **Configurar el Entorno del Emulador:** Trabajar en local para simular la degradación de red y los índices antes de realizar el despliegue a la Google Play Store.

---

**REPORTE EVALUATIVO - ARQUITECTO DE DATOS MÓVILES**  
*El diseño de la base de datos documental implementado en BarberTurno es altamente funcional y está bien alineado al alcance del MVP, sin embargo, requiere optimización urgente en el filtrado de consultas a nivel de servidor (Firestore queries) y restricción de lectura en reglas de seguridad para alcanzar estándares óptimos de producción móvil.*
# Nota de interpretación actual

- Si este reporte menciona estructuras de puntos heredadas, deben leerse como parte del diseño histórico y no como la fuente principal de verdad de la implementación actual.
- Hoy la experiencia visible de fidelidad se calcula desde las citas atendidas y el valor `pointsAwarded`.
- Para la defensa, este reporte sirve como soporte del modelo de datos, pero debe contrastarse con el código vigente antes de afirmar cierres totales.
