# INFORME TÉCNICO DE AUDITORÍA DE BASE DE DATOS MÓVIL
**Proyecto:** BarberTurno
**Rol:** Auditor Técnico Senior de Base de Datos para Aplicaciones Móviles

---

## 1. Resumen Ejecutivo
El presente informe consolida la auditoría técnica de la base de datos documental (Cloud Firestore) implementada para la aplicación móvil **BarberTurno**. Se ha validado la alineación de la arquitectura de datos existente con los requerimientos del MVP v1. La evaluación concluye que el esquema es sólido, desnormalizado correctamente para el contexto NoSQL, pero presenta oportunidades de mejora críticas en rendimiento de red (índices compuestos) y seguridad (reglas de lectura). No se requiere un rediseño de la base de datos, sino la aplicación de optimizaciones.

## 2. Contextualización
BarberTurno es una aplicación móvil desarrollada en Flutter orientada a la gestión de citas para barberías independientes. La base de datos elegida es Cloud Firestore, la cual provee sincronización en tiempo real y persistencia offline. La arquitectura del código sigue los principios de Clean Architecture y utiliza el patrón BLoC para la gestión de estados. El alcance de esta auditoría se limita estrictamente a la capa de datos existente para el MVP v1.

## 3. Descripción de la Base de Datos
- **Gestor:** Cloud Firestore (NoSQL Documental)
- **Paradigma:** Orientado a documentos, sin esquema estricto (schema-less), basado en colecciones jerárquicas.
- **Estrategia de Almacenamiento:** Desnormalización estratégica para optimizar lecturas (ej. `clientName` y `barberName` almacenados en la colección de citas).

## 4. Inventario de Entidades (Colecciones Raíz)
La base de datos se estructura en 5 colecciones principales:
1. `users`: Perfiles de usuarios y roles (client, barber, admin).
2. `services`: Catálogo de servicios ofrecidos.
3. `appointments`: Registro transaccional de citas.
4. `schedules`: Horarios, configuración global y bloqueos.
5. `barbers`: Información pública y específica de los barberos (derivada de users).

## 5. Auditoría del Modelo
El modelo actual respeta las mejores prácticas de NoSQL para aplicaciones móviles. Las relaciones 1:N (Usuario -> Citas, Barbero -> Citas) se manejan por referencia cruzada de UIDs en los documentos, lo cual es correcto. La relación 1:1 entre `users` y `barbers` garantiza separación de datos privados y públicos.
**Evaluación:** Aprobado.

## 6. Integridad
Al ser una base de datos NoSQL, no existen llaves foráneas (Foreign Keys) estrictas a nivel de motor. La integridad referencial depende de la lógica de aplicación (Clean Architecture / Repositorios).
- La eliminación de un servicio no rompe el historial porque `appointments` guarda el `serviceName` y `servicePrice` históricamente.
**Evaluación:** Aprobado.

## 7. Validación del MVP
El esquema cubre las funcionalidades del MVP v1 definidas para el alcance actual:
- Autenticación (vía Firebase Auth enlazado con `users`).
- Visualización de servicios y barberos.
- Creación, confirmación, rechazo y visualización de citas.
- Gestión de bloqueos (a través de `schedules`).
**Evaluación:** Aprobado. El alcance no se ha excedido.

## 8. Persistencia
Firestore maneja nativamente la persistencia offline de los datos, lo cual es ideal para redes latinoamericanas inestables. Las lecturas desde caché reducen el consumo de la red de manera significativa. 

## 9. Integración con el Código
El acceso a datos se centraliza en la capa `data/datasources` y `data/repositories` siguiendo *Clean Architecture*. Las entidades del dominio se transforman en Modelos con soporte de serialización (`fromFirestore` / `toJson`). El uso de `Streams` de Firestore para notificaciones en tiempo real in-app encaja con el flujo reactivo de `flutter_bloc`.

## 10. Seguridad
- **Reglas actuales:** Restricciones correctas en `users` para evitar escalación a rol `admin`.
- **Hallazgo Crítico:** La regla `allow read: if isAuthenticated();` en la colección `appointments` expone las citas de todos los clientes. 
- **Recomendación:** Ajustar para que un cliente solo pueda leer sus propias citas, y los barberos/admins lean de forma global o filtrada por rol.

## 11. Rendimiento
- **Hallazgo Crítico:** Descarga masiva de la colección `appointments` para filtrar las citas del día directamente en la memoria del dispositivo con código Dart.
- **Impacto:** Alto consumo de batería, ralentización de la interfaz y un incremento innecesario en la facturación de lecturas de Firebase.

## 12. Diccionario de Datos Técnico (Resumen)
| Colección | Campo Clave | Tipo | Descripción |
| :--- | :--- | :--- | :--- |
| **users** | `uid` (DocID) | string | ID de Firebase Auth. |
| | `role` | string | `client`, `barber`, o `admin`. |
| **appointments**| `status` | string | `pending`, `confirmed`, `rejected`, `completed`, `cancelled`. |
| | `dateTime` | timestamp | Fecha/hora exacta de inicio de la reserva. |
| **schedules** | `openHour` / `closeHour`| int | Horas operativas del negocio (documento `config`). |

## 13. Matriz Pantalla-Datos-CRUD
| Pantalla (Presentación) | Colecciones Involucradas | Operación (CRUD) |
| :--- | :--- | :--- |
| **Login / Registro** | `users` | Leer / Crear |
| **Catálogo de Servicios** | `services` | Leer |
| **Lista de Barberos** | `barbers` | Leer |
| **Agendar Cita** | `appointments` | Crear |
| **Agenda Diaria (Barbero)** | `appointments`, `schedules`| Leer, Actualizar (Estado) |

## 14. Flujo Completo de Datos
1. Cliente Autenticado consulta `barbers` y `services` (Lectura).
2. Selecciona un barbero, calcula disponibilidad cruzando `appointments` (del barbero) y `schedules` (config general y bloqueos).
3. Genera un nuevo documento en `appointments` (Escritura).
4. El dispositivo del Barbero, suscrito al Stream de `appointments`, recibe la nueva cita (Lectura en tiempo real).
5. El Barbero actualiza el campo `status` a `confirmed` (Actualización).

## 15. Riesgos Identificados
- **Concurrencia de reservas:** Dos clientes tomando el mismo turno simultáneamente (solucionable con `runTransaction`).
- **Costos de infraestructura:** Costos por reads masivos en calendarios debido a la falta de índices compuestos.
- **Fuga de datos:** Clientes leyendo horarios de otros clientes si manipulan el cliente REST/SDK de Firebase de forma maliciosa.

## 16. Calidad Arquitectónica
El diseño es de alta calidad y muy bien alineado al stack (Flutter + Firebase). Entiende perfectamente que en bases documentales "la lectura prima sobre la escritura", evidenciado en los procesos de desnormalización del `serviceName` y `clientName`.

## 17. Recomendaciones
1. **Optimizar `AppointmentRepository`:** Implementar `.where('dateTime', isGreaterThanOrEqualTo: start).where('dateTime', isLessThan: end)` para delegar el filtrado al servidor.
2. **Crear Índices Compuestos:** En la consola de Firebase, añadir índice para `appointments` (`barberId` ASC, `dateTime` ASC).
3. **Transactions:** Usar `FirebaseFirestore.instance.runTransaction` para verificar concurrencia antes de asentar una nueva reserva.
4. **Actualizar Reglas de Firestore:** Restringir la lectura de `appointments` basándose en `request.auth.uid`.

## 18. Conclusiones
La base de datos implementada satisface los objetivos del MVP v1 definidos para el proyecto. No se requiere, ni se aconseja, un rediseño de las colecciones ni un cambio a un motor SQL, pues el esquema es coherente con el negocio. La refactorización debe concentrarse en optimización de consultas (índices), seguridad (reglas de lectura) y transaccionalidad concurrente.

## 19. Preparación para Sustentación
**Puntos clave para defender frente al docente:**
- **¿Por qué Firebase y no SQL?** Por la necesidad de sincronización en tiempo real (notificaciones in-app del MVP) y manejo offline.
- **¿Por qué el precio del servicio está duplicado en la cita?** Principio de "Inmutabilidad de datos históricos"; si un corte sube de precio mañana, las auditorías de ingresos de ayer no deben alterarse.
- **¿Cómo se previene el fraude?** A través de `firestore.rules` que validan que el `clientId` de la cita sea igual al `uid` del usuario que ejecuta la petición.

## 20. Anexos
- *Ver `REPORTE_DATABASE.md` para detalle completo de campos, índices en JSON y ejemplos de Seed Data.*
- *Ver especificación de Arquitectura en `AGENTS.md`.*
# Aclaración de vigencia

- Este informe debe usarse como evidencia histórica del análisis de base de datos.
- Si hay diferencias con el código actual, manda la implementación vigente.
- En particular, la fidelidad visible hoy se apoya en las citas atendidas y no en un saldo manual separado.
