# ENTREGABLE COMPLEMENTARIO - EVALUACIÓN POR RÚBRICA
**Proyecto:** BarberTurno
**Objetivo:** Cubrir de forma estricta los criterios de "Excelente" de la rúbrica de evaluación de Base de Datos.

---

## CRITERIO 2: Diagnóstico de Datos del MVP (3 pts)
**Clasificación y Naturaleza de los Datos:**

| Dato / Campo | Colección | Obligatoriedad | Sensibilidad | Persistencia | Naturaleza / Validación |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **UID (Firebase)** | `users`, `barbers` | **Obligatorio** | Sensible (Identity) | Persistente | Autogenerado por Firebase Auth |
| **Teléfono** | `users` | **Obligatorio** | Sensible (PII) | Persistente | Regex: Formato internacional (+51...) |
| **Nombre Completo** | `users` | **Obligatorio** | Público | Persistente | Mínimo 3 caracteres, sin números |
| **Rol** | `users` | **Obligatorio** | Crítico / Sensible | Persistente | Valores: `client`, `barber`, `admin` |
| **Especialidad** | `barbers` | Recomendado | Público | Persistente | String corto (máx 50 caracteres) |
| **Nombre del servicio** | `services` | **Obligatorio** | Público | Persistente | Texto descriptivo del catálogo |
| **Duración del servicio** | `services` | **Obligatorio** | Público | Persistente | Entero en minutos, validado por bloques |
| **Estado de servicio** | `services` | **Obligatorio** | Público | Persistente | `true/false` para ocultar o mostrar |
| **Fecha y hora de cita** | `appointments` | **Obligatorio** | Sensible operativa | Persistente | Timestamp > fecha actual |
| **Sucursal** | `branches` | Recomendado | Público | Persistente | Nombre y dirección de sede |
| **Promoción / cupón** | `promotions` | Recomendado | Público | Persistente | Código, porcentaje y vigencia |
| **Slot ocupado** | `busy_slots` | **Obligatorio** | Público mínimo | Temporal/operativa | Solo barberId, dateTime y duración |
| **Foto de Perfil** | `users`, `barbers`| Postergable | Público | Persistente | URL válida a Storage (máx 2MB) |
| **Estado de Cita** | `appointments` | **Obligatorio** | Público | Temporal/Mutante | Valores: `pending`, `confirmed`, etc. |
| **Notas de Cita** | `appointments` | Innecesario/Opcional | Privado | Persistente | String texto libre |
| **GPS / Sensores** | - | Innecesario | N/A | N/A | El MVP actual no requiere geolocalización |

---

## CRITERIO 5: Diccionario de Datos Avanzado (2 pts)
*(Extensión del diccionario básico, conectando campos con la UI y reglas de negocio)*

| Colección / Entidad | Campo | Tipo | Obligatorio | Descripción y Validación | Ejemplo Práctico | Pantalla Relacionada |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **services** | `price` | Decimal | **SÍ** | Costo monetario. Validar que sea `> 0`. | `25.50` | Catálogo, Detalle de Reserva |
| **services** | `durationMinutes` | Entero | **SÍ** | Tiempo en minutos. Validar en bloques de 15 o 30. | `30` | Configuración Admin, Motor de Agenda |
| **services** | `isActive` | Boolean | **SÍ** | Permite ocultar o activar el servicio sin borrarlo. | `true` | Catálogo, Panel Admin |
| **appointments** | `dateTime` | Timestamp | **SÍ** | Fecha de reserva. Validar que sea mayor a `Date.now()`. | `2026-07-15T14:30:00Z` | Calendario Cliente, Agenda Barbero |
| **appointments** | `status` | String | **SÍ** | Debe ser uno de: `pending`, `confirmed`, `rejected`, `completed`, `cancelled`. | `confirmed` | Agenda Barbero, Historial |
| **appointments** | `servicePrice` | Decimal | **SÍ** | Se desnormaliza para conservar historial y reportes. | `25.00` | Reportes, Ingresos |
| **appointments** | `branchName` | String | Opcional | Permite mostrar la sede sin hacer otra consulta. | `Centro` | Reserva, Historial |
| **schedules** | `workingDays` | Array[Int] | **SÍ** | Días laborables. Rango: `1` a `7`. | `[1,2,3,4,5,6]` | Ajustes de Negocio (Admin) |
| **busy_slots** | `dateTime` | Timestamp | **SÍ** | Slot ocupado sin datos personales. | `2026-07-15T14:30:00Z` | Motor de Disponibilidad |
| **branches** | `isActive` | Boolean | **SÍ** | Activa o desactiva una sede. | `true` | Selector de sucursal |
| **promotions** | `discountPercentage` | Entero | **SÍ** | Descuento entero entre 1 y 100. | `15` | Reserva con cupón |

---

## CRITERIO 6: Matriz Pantalla-Dato-Consulta (2 pts)
**Trazabilidad completa desde la UI hasta la Base de Datos:**

| Pantalla | Acción del Usuario (UI) | Dato Usado (Input) | Colección | Consulta / Operación (CRUD) | Resultado Visible |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Registro** | Clic en "Crear Cuenta" | Email, Password, Nombre, Teléfono | `users` | **CREATE:** `insert(uid, datos)` | Redirección al Home (Sesión iniciada) |
| **Home Cliente** | Entrar a la app | N/A | `services` | **READ:** `select * from services where isActive=true` | Grid con catálogo de servicios |
| **Reserva** | Seleccionar slot y confirmar | ID Barbero, ID Servicio, Fecha | `appointments` | **CREATE:** `insert(cita)` + Transaction | Mensaje "Reserva Exitosa" |
| **Agenda Barbero**| Abrir vista de agenda | Fecha actual (Hoy) | `appointments` | **READ:** `select * where barberId=x AND dateTime between inicio y fin order by dateTime`| Lista cronológica de clientes del día |
| **Agenda Barbero**| Clic en "Confirmar" | ID de Cita | `appointments` | **UPDATE:** `update status = 'confirmed'` | La cita cambia a color verde |
| **Mis Citas** | Abrir historial personal | UID del cliente | `appointments` | **READ:** `select * where clientId=x order by dateTime desc` | Lista de próximas citas e historial |
| **Panel Admin** | Entrar al dashboard | N/A | `appointments` | **READ:** `select * order by dateTime desc` | KPI, reportes y citas recientes |
| **Gestión Admin** | Crear/editar servicio | Nombre, duración, precio | `services` | **CREATE/UPDATE/DELETE** | Catálogo actualizado |
| **Bloqueo Barbero** | Bloquear o liberar horario | Fecha, hora | `busy_slots` / `schedules` | **CREATE/DELETE** | Horario bloqueado o disponible |

---

## CRITERIO 7: Consultas del MVP y Operaciones CRUD (2 pts)
**Sintaxis SQL Equivalente para operaciones críticas (Pseudocódigo):**

**1. Listar Catálogo Activo (Cliente):**
```sql
SELECT id, name, price, duration_minutes, image_url 
FROM services 
WHERE is_active = TRUE;
```

**2. Obtener la Agenda del Día de un Barbero (Lectura Indexada):**
```sql
SELECT * FROM appointments 
WHERE barber_id = 'uid_del_barbero' 
  AND date_time >= '2026-07-15 00:00:00' 
  AND date_time < '2026-07-16 00:00:00' 
ORDER BY date_time ASC;
```

**3. Obtener citas del cliente (historial y próximas):**
```sql
SELECT * FROM appointments
WHERE client_id = 'uid_del_cliente'
ORDER BY date_time DESC;
```

**4. Crear una Reserva (Transacción):**
```sql
-- Pseudo-validación de concurrencia
IF NOT EXISTS (SELECT 1 FROM appointments WHERE barber_id = 'b1' AND date_time = 'fecha') THEN
    INSERT INTO appointments (client_id, barber_id, service_id, date_time, status)
    VALUES ('c1', 'b1', 's1', 'fecha', 'pending');
END IF;
```

**5. Actualizar estado de cita (Barbero confirma):**
```sql
UPDATE appointments 
SET status = 'confirmed' 
WHERE id = 'id_de_cita' AND barber_id = 'uid_del_barbero_logueado';
```

**6. Registrar un bloqueo anónimo de horario:**
```sql
INSERT INTO busy_slots (barber_id, date_time, duration_minutes)
VALUES ('uid_barbero', '2026-07-15 14:30:00', 30);
```

---

## CRITERIO 8: Datos de prueba, guía de implementación y defensa técnica (2 pts)

### Datos de prueba recomendados

| Entidad | Ejemplo | Objetivo de prueba |
| :--- | :--- | :--- |
| `services` | Corte Clásico, Barba, Lavado | Probar catálogo y reservas |
| `barbers` | Juan Pérez, Luis Rojas | Probar asignación de barbero |
| `appointments` | Reserva pendiente y confirmada | Probar agenda, historial y estados |
| `busy_slots` | Bloqueo de horario 10:00 AM | Probar cálculo de disponibilidad |
| `branches` | Sede Centro, Sede Norte | Probar selector multisedes |
| `promotions` | CUPON10, BARBA15 | Probar descuentos y validación |

### Guía breve de implementación

1. Configurar Firebase y desplegar reglas.
2. Crear los índices compuestos en Firestore.
3. Cargar los datos semilla de prueba.
4. Validar que el cliente pueda reservar.
5. Validar que el barbero pueda confirmar o rechazar.
6. Validar reportes y filtros del admin.

### Argumentos para la defensa técnica

- La base de datos elegida es Firestore porque el proyecto necesita tiempo real, sincronización móvil y flexibilidad documental.
- Los campos desnormalizados (`serviceName`, `servicePrice`, `barberName`) existen para preservar historial y facilitar reportes.
- Los slots anónimos (`busy_slots`) separan disponibilidad de identidad, mejorando privacidad.
- Los índices compuestos permiten que la agenda diaria y el historial se consulten sin cargar documentos innecesarios.
