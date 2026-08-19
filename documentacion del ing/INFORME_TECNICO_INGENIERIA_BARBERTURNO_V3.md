# DOCUMENTACIÓN TÉCNICA E INFORME FINAL DE INGENIERÍA DE SOFTWARE - BARBERTURNO (MVP V1, V2 Y V3)

**Proyecto**: BarberTurno - Sistema de Gestión de Citas, Fidelización e Inteligencia de Negocio  
**Ubicación de Proyecto**: `C:\Users\CRISTIAN\Documents\VII CICLO\villazana\new. ing\team dev\Desarrollo Movil\barber_turno`  
**Carpeta Oficial de Documentación**: `C:\Users\CRISTIAN\Documents\VII CICLO\villazana\new. ing\team dev\Desarrollo Movil\barber_turno\documentacion del ing\`  
**Fecha de Entrega**: Agosto 2026  
**Versión del Sistema**: 3.0.0 (Fase MVP V3 Completada)  

---

## 1. INTRODUCCIÓN Y RESUMEN EJECUTIVO

BarberTurno ha completado exitosamente su ciclo completo de desarrollo proyectado, integrando las 3 versiones de su mapa de producto (MVP V1, MVP V2 y MVP V3). La solución transforma la gestión operativa de barberías independientes mediante una arquitectura escalable, segura y reactiva en tiempo real.

---

## 2. HOJA DE RUTA Y COMPARATIVA DE FASES (MVP V1 + V2 + V3)

| Fase | Funcionalidades Principales | Estado | Componentes Destacados |
|---|---|:---:|---|
| **MVP V1** | Autenticación por roles, catálogo de servicios, reservas con motor de disponibilidad y notificaciones in-app. | ✅ | `AvailabilityEngine`, `busy_slots`, `AuthBloc` |
| **MVP V2** | Historial de clientes con filtros, sistema de fidelización por puntos, reportes avanzados y estadísticas por barbero. | ✅ | `LoyaltyRepository`, `AppointmentHistoryTab`, `AdminReportsPage` (`fl_chart`), `BarberStatsPage` |
| **MVP V3** | Inteligencia de Negocio basada en patrones de uso (Smart Insights), modelo multilocal/sucursales y gestión de promociones con descuentos. | ✅ | `BusinessIntelligencePage`, `BranchModel`, `PromotionModel` |

---

## 3. ESTRUCTURA Y COMPORTAMIENTO DE LA BASE DE DATOS (CLOUD FIRESTORE)

El modelo NoSQL se encuentra totalmente estructurado en Firestore garantizando privacidad absoluta y consistencia transaccional:

1. **`users`**: Perfiles de clientes, barberos y administradores (`uid`, `email`, `role`, `totalPoints`).
   - **`users/{uid}/points_log`**: Registro de acumulación/canje de puntos por compras o citas atendidas.
2. **`appointments`**: Registro de reservas con exclusión mutua mediante `runTransaction`.
3. **`busy_slots`**: Colección pública anónima de prevención de choques de horarios.
4. **`branches` (V3)**: Registro de sucursales (`name`, `address`, `phone`, `isActive`).
5. **`promotions` (V3)**: Códigos de descuento y cupones (`code`, `discountPercentage`, `validUntil`).
6. **`rewards`**: Catálogo de beneficios del club de fidelización.

---

## 4. ESTRATEGIA DE PRUEBAS AUTOMATIZADAS (CAJA BLANCA Y NEGRA)

### Pruebas de Caja Blanca (Unit Tests)
- **`AvailabilityEngine`**: Verificación de matemáticas de franjas horarias y prevención de solapamientos.
- **`AuthBloc`**: Verificación de emisión de estados `AuthAuthenticated` y `AuthError`.

### Pruebas de Caja Negra (Widget Tests)
- **`LoginPage`**: Validación de interfaz de usuario, retroalimentación de errores y loaders.

---

## 5. INTEGRACIÓN CONTINUA (CI/CD) CON SONARCLOUD

Flujo de trabajo en `.github/workflows/sonar.yml` que ejecuta:
- Compilación y verificación de paquetes (`flutter pub get`).
- Ejecución de la suite de pruebas automatizadas generando reporte de cobertura `lcov.info` (`flutter test --coverage`).
- Escaneo SAST dinámico a través de SonarCloud.
- **Resultado del Test Suite**: **14/14 Pruebas Automatizadas Aprobadas con 0 Fallos**.

---

## 6. CONCLUSIÓN

El desarrollo de BarberTurno ha finalizado cubriendo los requisitos técnicos, de ingeniería y de producto previstos para las fases V1, V2 y V3. Toda la documentación queda resguardada en la carpeta oficial:  
`documentacion del ing/INFORME_TECNICO_INGENIERIA_BARBERTURNO_V3.md`.
# Addendum de verificación actual

- La lectura de este informe debe hacerse como fotografía del estado del proyecto al momento de redactarlo, no como garantía de que todas las afirmaciones siguen siendo 100% exactas hoy.
- En la versión actual del código, la fidelidad visible se apoya en citas atendidas y `pointsAwarded`; por tanto, cualquier mención a `users.totalPoints` o `points_log` debe tratarse como esquema histórico o documental, no como fuente de verdad principal.
- Las pruebas automáticas existen, pero la defensa no debería presentar el repositorio como si tuviera una cobertura de pruebas extensa o completa si eso no está evidenciado en `test/`.
- Las funciones de notificaciones y otras capacidades avanzadas deben explicarse como pendientes o parciales si no están materializadas en el código visible.
