# HexaBlock Suite — Flutter Mobile

App móvil de cuatro juegos hexagonales con **un motor genérico**. Implementación inicial y documentación de arquitectura basada en la revisión UML V4.

## Estado actual — 2026-12-01
- Implementados: `HexCoord`, `HexGeometry`, `HexAxis`, `HexDirection`, `BoardShape`, `Cell<TCell>`, `HexBoard<TCell>`, menú provisional de cuatro variantes.
- **Verificado por la desarrolladora en Windows:** `flutter analyze` sin errores (queda un aviso informativo de import obsoleto), `flutter test` con **11 pruebas exitosas** y `flutter run -d chrome` mostrando el menú.
- **No implementados:** `GameEngine`, reglas de juego, autentificación, sincronización, pantallas jugables y backend integrado.
- Importante: aquí se publica el **starter corregido**. Los archivos de plataforma generados localmente en `C:\desarrollo\frontend` (Android/web/etc.) deben incorporarse después mediante un commit desde el equipo; el asistente no puede acceder a ese disco.

## Tecnologías
Flutter 3.44.x / Dart 3.12+, Riverpod (previsto para MVVM), HTTP y SharedPreferences.

## Arquitectura — Clean Architecture
- **Dominio** `lib/domain/`: tablero, geometría y futuras reglas/engine; Dart puro.
- **Aplicación** `lib/application/` (previsto): casos de uso + puertos.
- **Adaptadores** `lib/presentation/` y `lib/infrastructure/` (previsto): ViewModels, UI mappers, adaptadores locales y HTTP.
- **Infraestructura**: Flutter, HTTP, almacenamiento local, DI.
- **Raíz de composición** `lib/config/` (prevista).

## Instalación desde el repositorio remoto
Este starter deliberadamente no contiene los archivos nativos de Android/iOS/web.
```bash
flutter create --project-name hexablock_frontend .
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```
Ejecutar `flutter create` solo si faltan las carpetas de plataforma. Si ya existen localmente, no sobrescribir `lib/main.dart` ni `pubspec.yaml`.

## UML (diseño objetivo, aún no implementado)
- [Dominio — motor y tablero](docs/uml/01_dominio_nucleo.mmd)
- [Dominio — variantes, Strategy, Factory y Builder](docs/uml/02_dominio_variantes.mmd)
- [Dominio — Observer y Command](docs/uml/03_dominio_eventos.mmd)
- [Aplicación — casos de uso](docs/uml/04_aplicacion.mmd)
- [Adaptadores e infraestructura](docs/uml/05_adaptadores_infraestructura.mmd)
- [Mapa de las cuatro capas](docs/uml/07_clean_capas.mmd)

## Patrones planeados
Strategy, Abstract Factory, Builder, Observer, Command; Adapter y Decorator (AOP) para capas externas. **No se han implementado aún en código**. No aplicamos DDD como requisito.

## Pruebas y entrega
`flutter test` comprueba geometría, igualdad de coordenadas, direcciones, rotación y tablero parametrizado (incluidos radios 2 y 4). Conservar pruebas, documentación, Pull Requests, CI y un [registro de uso de IA](docs/AI_USAGE.md). No subir secretos.

## Licencia
Pendiente de decisión del equipo.
