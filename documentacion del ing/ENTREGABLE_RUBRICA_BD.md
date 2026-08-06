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
| **appointments** | `dateTime` | Timestamp | **SÍ** | Fecha de reserva. Validar que sea mayor a `Date.now()`. | `2026-07-15T14:30:00Z` | Calendario Cliente, Agenda Barbero |
| **schedules** | `workingDays` | Array[Int] | **SÍ** | Días laborables. Rango: `1` a `7`. | `[1,2,3,4,5,6]` | Ajustes de Negocio (Admin) |

---

## CRITERIO 6: Matriz Pantalla-Dato-Consulta (2 pts)
**Trazabilidad completa desde la UI hasta la Base de Datos:**

| Pantalla | Acción del Usuario (UI) | Dato Usado (Input) | Colección | Consulta / Operación (CRUD) | Resultado Visible |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Registro** | Clic en "Crear Cuenta" | Email, Password, Nombre, Teléfono | `users` | **CREATE:** `insert(uid, datos)` | Redirección al Home (Sesión iniciada) |
| **Home Cliente** | Entrar a la app | N/A | `services` | **READ:** `select * from services where isActive=true` | Grid con catálogo de servicios |
| **Reserva** | Seleccionar slot y confirmar | ID Barbero, ID Servicio, Fecha | `appointments` | **CREATE:** `insert(cita)` + Transaction | Mensaje "Reserva Exitosa" |
| **Agenda Barbero**| Abrir vista de agenda | Fecha actual (Hoy) | `appointments` | **READ:** `select * where barberId=x AND dateTime=Hoy`| Lista cronológica de clientes del día |
| **Agenda Barbero**| Clic en "Confirmar" | ID de Cita | `appointments` | **UPDATE:** `update status = 'confirmed'` | La cita cambia a color verde |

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

**3. Crear una Reserva (Transacción):**
```sql
-- Pseudo-validación de concurrencia
IF NOT EXISTS (SELECT 1 FROM appointments WHERE barber_id = 'b1' AND date_time = 'fecha') THEN
    INSERT INTO appointments (client_id, barber_id, service_id, date_time, status)
    VALUES ('c1', 'b1', 's1', 'fecha', 'pending');
END IF;
```

**4. Actualizar estado de cita (Barbero confirma):**
```sql
UPDATE appointments 
SET status = 'confirmed' 
WHERE id = 'id_de_cita' AND barber_id = 'uid_del_barbero_logueado';
```
