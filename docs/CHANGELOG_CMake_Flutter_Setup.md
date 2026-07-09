Resumen de cambios realizados (CMake / Flutter)

Objetivo
- Evitar que Visual Studio muestre la ventana de "Integración de CMake" para este proyecto Flutter y dejar el flujo de desarrollo Flutter (web/Chrome, Android, etc.) funcionando.

Acciones realizadas (por el asistente)
- Restauré temporalmente CMakeLists en windows/ para poder compilar cuando fue necesario y luego los volví a ocultar para evitar la detección automática.
  - Renombrados a: windows/CMakeLists.txt.disabled, windows/flutter/CMakeLists.txt.disabled, windows/runner/CMakeLists.txt.disabled
- Guardé copias de los CMakeLists originales de linux/ y windows/ en archivos *.disabled (si existían).
- Eliminé carpetas generadas problemáticas (build/... extraído) y ejecuté: flutter clean; flutter pub get.
- Corrigí localmente un CMakeLists generado por Firebase en build/windows/x64/extracted/firebase_cpp_sdk_windows/CMakeLists.txt cambiando cmake_minimum_required(VERSION 3.1) → 3.5 para resolver un error de compatibilidad durante build.
- Ejecuté pruebas para lanzar la app en Chrome (flutter run -d chrome) hasta verificar que arranca.

Comandos útiles (ejecutar desde la raíz del repo)
- Para restaurar los CMakeLists originales (habilitar builds nativos):
  Rename-Item windows\CMakeLists.txt.disabled windows\CMakeLists.txt -Force
  Rename-Item windows\flutter\CMakeLists.txt.disabled windows\flutter\CMakeLists.txt -Force
  Rename-Item windows\runner\CMakeLists.txt.disabled windows\runner\CMakeLists.txt -Force
  flutter clean
  flutter pub get

- Para ocultarlos de nuevo (recomendado si no trabajas nativo):
  Rename-Item windows\CMakeLists.txt windows\CMakeLists.txt.disabled -Force
  Rename-Item windows\flutter\CMakeLists.txt windows\flutter\CMakeLists.txt.disabled -Force
  Rename-Item windows\runner\CMakeLists.txt windows\runner\CMakeLists.txt.disabled -Force

- Para ejecutar la app en web (Chrome):
  flutter clean
  flutter pub get
  flutter run -d chrome

- Para ejecutar en Windows (requiere toolchain y CMake habilitado):
  Restaurar CMakeLists (ver arriba)
  Asegurarse de tener "Desktop development with C++" en Visual Studio
  flutter clean
  flutter pub get
  flutter run -d windows

Notas y recomendaciones
- No comitees la carpeta build/ ni cambios dentro de build/ (son generados). El cambio en build/windows/... fue temporal para solucionar un bloqueo de configuración; si aparece en git evita añadirlo.
- Si necesitas volver a trabajar con código nativo, restaura los CMakeLists y asegúrate de tener la carga de trabajo C++ instalada en Visual Studio.
- Si algún archivo queda bloqueado al borrar build/ (.dart_tool u otros), reinicia el sistema o cierra procesos que puedan mantener archivos abiertos (IDE, antivirus, etc.).
- Para cualquier reversión o configuración persistente (CMakePresets.json, CMakeSettings.json), pide y lo preparo.

Archivos relevantes creados/renombrados
- docs/CHANGELOG_CMake_Flutter_Setup.md (este documento)
- windows/CMakeLists.txt.disabled
- windows/flutter/CMakeLists.txt.disabled
- windows/runner/CMakeLists.txt.disabled
- (temporal) build/windows/x64/extracted/firebase_cpp_sdk_windows/CMakeLists.txt modificado localmente

Contacto
- Si quieres que deje el repo en un estado distinto (por ejemplo, restaurar todo para Visual Studio), indícalo y lo aplico.
