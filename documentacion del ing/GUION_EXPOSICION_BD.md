# GUION DE EXPOSICIÓN - DISEÑO DE BASE DE DATOS
**Proyecto:** BarberTurno
**Expositores:** Cristian Soto y Christian Prieto

---

## 1. INTRODUCCIÓN (El Problema y la Solución)

*   **El Problema:** Las barberías independientes sufren de desorden al manejar sus agendas (WhatsApp, cuadernos). Hay cruce de horarios y no hay control centralizado.
*   **La Solución:** Una app móvil con un motor de disponibilidad en tiempo real.
*   **Elección del Gestor (Justificación Técnica):** Elegimos **Cloud Firestore (NoSQL)**. ¿Por qué? Porque necesitamos que cuando un barbero confirme una cita, el celular del cliente se actualice al instante sin recargar la pantalla (sincronización en tiempo real). Además, Firestore guarda caché local, permitiendo que la app funcione en redes móviles inestables.

## 2. EL MODELO DE DATOS (Las 5 Colecciones)
*(Aquí muestras el diagrama visual generado en dbdiagram.io)*
**"Nuestra base de datos está estructurada en 5 colecciones principales. Hemos usado 'desnormalización estratégica' para optimizar la velocidad en móviles."**

1.  **`users`:** Guarda el perfil base y el *rol* (`client`, `barber`, `admin`).
2.  **`barbers`:** Está separada de `users` (relación 1:1) por seguridad. Aquí guardamos la foto y especialidad que ve el público, ocultando los datos privados.
3.  **`services`:** Es el catálogo. Guarda nombre, precio y lo más importante: la **duración en minutos**, que es clave para calcular los espacios de tiempo.
4.  **`appointments` (Citas):** Es el corazón transaccional. **Ojo aquí:** Guardamos el *nombre* y el *precio* del servicio dentro de la cita. Esto es a propósito; si mañana el corte sube de precio, el historial contable de las citas pasadas no debe alterarse.
5.  **`schedules` (Horarios):** Guarda la configuración de apertura/cierre del local y los bloqueos manuales de los barberos.

## 3. TRAZABILIDAD (De la Pantalla a la Base de Datos)
**"Para demostrar la conexión entre nuestra Interfaz y la Base de Datos, explicaremos el flujo principal:"**

*   **Paso 1 (Catálogo):** Cuando el cliente entra, la pantalla hace un `SELECT` a la colección `services` para mostrar los cortes.
*   **Paso 2 (Motor de Disponibilidad):** ¿Cómo calculamos las horas libres? La app consulta `schedules` para ver a qué hora abre el local, le resta las citas confirmadas de `appointments`, y pinta en la pantalla solo los espacios disponibles.
*   **Paso 3 (La Reserva):** Al tocar "Confirmar", hacemos un `INSERT` en `appointments`. **Seguridad:** Usamos *Transacciones* de Firestore para evitar que dos clientes ganen el mismo turno en el mismo milisegundo.

## 4. SEGURIDAD Y RENDIMIENTO (El valor agregado)
**"Como ingenieros, no solo creamos tablas, también diseñamos seguridad y rendimiento."**

*   **Reglas de Seguridad:** Hemos configurado Reglas en la nube para evitar "Escalación de privilegios". Un cliente no puede inyectar código para cambiarse el rol a `admin`. Además, restringimos la lectura para que un cliente solo pueda descargar *sus propias citas* y no espiar a los demás.
*   **Optimización de Costos (Índices):** Para que Firebase no nos cobre miles de lecturas innecesarias, la agenda del barbero no descarga todas las citas históricas. Creamos un **Índice Compuesto** (`barberId` + `dateTime`) para que el motor en la nube filtre y mande al celular *solo* las 15 citas del día actual.

## 5. CONCLUSIÓN Y DEFENSA
**"En conclusión, el modelo propuesto no solo cumple el 100% de los requerimientos del MVP, sino que aplica estándares de industria móvil: es tolerante a fallos de red, protege la privacidad de los usuarios y está optimizado en costos de nube."**

---

### 💡 PREGUNTAS CLAVE QUE TE PUEDE HACER EL INGENIERO (Y CÓMO RESPONDER)

**P: ¿Por qué usaron NoSQL en lugar de SQL si tienen entidades relacionadas?**
*R: "Porque el MVP exige que el cliente vea la confirmación de la cita en tiempo real. Firestore nos da los 'Streams' (WebSockets) gratis de forma nativa. Si usábamos SQL/PostgreSQL, hubiéramos tenido que programar un servidor propio con Socket.io, lo cual excede el alcance y costo del MVP."*

**P: En tu tabla Citas guardas el 'servicePrice'. Eso es redundancia de datos, rompe la 3ra Forma Normal.**
*R: "Es correcto, rompe la normalización relacional, pero en NoSQL aplicamos 'Desnormalización'. Guardar el precio en la cita garantiza la inmutabilidad histórica. Si hoy cobro 25 por un corte, la cita guarda 25. Si mañana subo el catálogo a 30, la auditoría del mes pasado no se altera porque la cita conservó el precio original."*

**P: ¿Cómo aseguras que un cliente malicioso no reserve citas a nombre de otro?**
*R: "A través de las Firestore Security Rules en el servidor. La regla exige que el `clientId` que viaja en el JSON de la nueva reserva sea exactamente igual al `uid` del token de autenticación de quien hace la petición."*
