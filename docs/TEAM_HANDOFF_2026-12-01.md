# HexaBlock Suite — Informe de avance, riesgos y plan de entrega
**Corte:** 1 de diciembre de 2026 · **Entrega:** lunes 14 de diciembre de 2026  
**Estado:** documento de coordinación del equipo; distinguir explícitamente implementado, probado, diseñado y pendiente.  
**Repositorios:** [Frontend](https://github.com/mela-fg/hexablock-frontend) · [Backend](https://github.com/mela-fg/hexablock-backend)

> **Decisión inmediata:** priorizar motor genérico real, cuatro variantes demostrables, integración y pruebas. Los diagramas y documentos se ajustarán al código, no al revés. El plazo es exigente: implementar funcionalidades en paralelo si hay disponibilidad y limitar mejoras no obligatorias.

## 1. Resumen ejecutivo
HexaBlock Suite es una **app móvil Flutter/Dart** de cuatro rompecabezas hexagonales que reutilizan **un único motor genérico**. El servidor **Node.js + TypeScript + Express** ofrece cuentas, progreso, niveles y puntuaciones, a desarrollar. Se aplica Clean Architecture (Dominio, Aplicación, Adaptadores de interfaz, Infraestructura), MVVM para interfaz móvil, SOLID, generics y patrones Strategy, Abstract Factory, Builder, Observer y Command. **No se está aplicando DDD como requisito del proyecto.**

### Confirmado y probado
- Flutter instalado en Windows y aplicación ejecutada en **Chrome como vista provisional de desarrollo**. El objetivo sigue siendo **Android**; el emulador aún no está configurado.
- Menú inicial con **Hexa Lines / Hexa Fit / Hexa Sort / Hexa Merge**; **todavía no son pantallas jugables**.
- Dominio inicial: `HexCoord`, `HexGeometry`, `HexDirection`, `HexAxis`, `BoardShape`, `Cell<TCell>` y `HexBoard<TCell>`.
- Bug de las excepciones: se reemplazaron usos incorrectos de `RangeError.value(...)` por `ArgumentError.value(...)`; pruebas asociadas ajustadas.
- **11/11 pruebas** del starter en GitHub y en local; posteriormente **19/19 pruebas en el equipo local** tras añadir `GameStatus`, `GameSession<TState>` y ocho pruebas nuevas. Las nuevas clases/tests se incorporan en la PR de este informe y requieren validar GitHub Actions antes de considerarlas integradas en `main`.
- GitHub: frontend sincronizado tras PR #1 (fusión a `main`); documentación Mermaid bajo `docs/uml`. Backend inicial con `GET /health`, prueba HTTP y CI **verde** después de corregir cache sin lockfile y autorización de `esbuild`.
- `IGameRules<TCell,TMove,TState>` fue **propuesto** en conversación para Strategy; **no se ha confirmado su implementación local ni pruebas**. `GameEngine` y las cuatro reglas **aún no están implementados**.

## 2. Arquitectura acordada y división de responsabilidades
| Capa | Frontend — Flutter/Dart | Backend — Node/TS/Express |
|---|---|---|
| Dominio | Geometría, `HexBoard<TCell>`, `GameSession<TState>`, motor y reglas (estas últimas, pendientes) | Usuarios, progreso, puntuaciones, niveles y validaciones (pendiente) |
| Aplicación | Iniciar partida, aplicar movimiento, undo/redo, consultar niveles, guardar/sincronizar | Registro, login, guardar/consultar progreso, rankings, obtener/editar niveles |
| Adaptadores | ViewModel, mapeadores, adaptadores HTTP/locales | Controladores REST, DTOs, adaptadores de repositorio |
| Infraestructura | Flutter, Riverpod, HTTP, preferencias locales | Express, Prisma/PostgreSQL, JWT, hashing, Docker (planificados) |

**Separación clave:** las reglas de juego se ejecutan inicialmente en el frontend; el backend administra servicios persistentes/compartidos. En seguridad futura, los puntajes del cliente no deben considerarse auténticos sin validación del servidor.

**Instanciaciones del motor planeadas** (deben quedar explícitas en UML):
- Lines: `GameEngine<Color,PlacePieceMove,LinesState>`
- Fit: `GameEngine<PieceId,FitMove,FitState>`
- Sort: `GameEngine<ColorStack,PlaceStackMove,SortState>`
- Merge: `GameEngine<int,SlideMove,MergeState>`

El contrato común debe ser agnóstico a las cuatro variantes. No imponer `TCell extends IMergeable<TCell>` a todo el motor solo por Merge. Documentar restricciones reales, p. ej. `TState extends Object`, sin crear herencias innecesarias. **Motor único no significa Singleton:** se instanciará mediante fábricas.

## 3. Variantes y alcance funcional pendiente
| Variante | Mecánicas que deben demostrarse | Riesgo |
|---|---|---|
| **Hexa Lines** | Radio 4 (61 celdas), bandeja de 3 piezas, colocar polihexaedros, completar y limpiar líneas en 3 ejes, puntuación/combo, condición de pérdida | Medio |
| **Hexa Fit** | Tableros configurables, ≥15 niveles, colocar/rotar 60°, reposicionar, undo/redo ilimitados, estrellas por movimientos y tiempo | Alto |
| **Hexa Sort** | Radio 2 (19 celdas), pilas de colores, transferencias en cascada, eliminar 10 del mismo color, ≥10 niveles | Alto |
| **Hexa Merge** | Radio 2 (19 celdas), deslizamiento en 6 direcciones, fusión de iguales, aparición de 2/4 tras movimientos válidos, undo de 1 paso, objetivo/endless a definir | Alto |

**Ambigüedades a aclarar con profesor/equipo:** conteo de movimientos tras deshacer en Fit; criterio exacto de estrellas; relación entre objetivo y modo endless en Merge; estructura/autoría de los niveles y las reglas exactas de la bandeja en Sort.

## 4. CRÍTICO: correcciones de arquitectura que afectan código
1. **Definir pronto contratos del motor:** `GameStatus`, `GameSession<TState>`, `MoveResult`, `IGameRules<TCell,TMove,TState>`, `GameEngine<TCell,TMove,TState>`, `RuleResolution`, snapshots y resultados de turno. Separar `isValid`, `apply`, `resolve`, `evaluateEnd`.
2. **Atomicidad del turno:** `HexBoard<TCell>` es mutable; antes de aplicar reglas, definir copia/snapshot para que un error no deje el tablero a medias y para soportar undo/redo. Sin esta decisión, Command es frágil.
3. **Command consistente:** `ApplyMoveUseCase` debe pasar por `CommandHistory` (o una abstracción equivalente); de lo contrario, `UndoMoveUseCase` carece de historial. Añadir `RedoMoveUseCase`, `IUndoPolicy`, incluyendo políticas sin undo, un paso e ilimitada.
4. **Eventos/Observer y aleatoriedad:** `IGameEventPublisher` debe tener implementación y eventos concretos; añadir generador con semilla inyectable (`IRandomSeeded`/puerto RNG) para pruebas deterministas y aparición de fichas de Merge.
5. **SOLID y patrones respaldados por código:** Strategy reglas/score, Factory por variante, Builder para definición de niveles, Command para movimientos, Observer para eventos; Decorator/AOP para logging/métricas sin mezclar interfaz con dominio. Evitar un motor Singleton.
6. **Contrato de piezas y progreso:** definir `IPieceSource<TPiece>`, objetos de piezas, `IProgressModel`/modelos de high score vs. niveles con estrellas, políticas de scoring y estados específicos.
7. **Pruebas:** nombrar `should_[expected]_when_[condition]`; no renombrar todo sin verificar las pruebas. Añadir tests para cambios de fase, movimientos inválidos, fin de partida, undo/redo, aleatoriedad sembrada y variantes.

## 5. DOCUMENTACIÓN: hallazgos del compañero (pendientes de contrastar con rúbrica oficial)
**Prioridad P1 — corregir en paralelo, no bloquear el motor:**
- `docs/EXTENSIBILITY.md` y diagrama de extensibilidad (motor en centro, cuatro variantes, puntos de extensión para quinta). Falta también archivo numerado `06` entre `05` y `07` en frontend.
- UML: concretar genéricos correctamente, tipos/contratos ausentes (`GameStatus`, `MoveResult`, `RuleResolution`, `GameSnapshot`, piezas, stacks), relaciones `IGameFactory`/scoring/piece source, estados y movimientos, colores/estereotipos por capa. Actualizar UML para reflejar métodos reales de `HexBoard`, `HexGeometry`, `BoardShape` y visibilidad pública de `Cell`.
- Backend: incorporar `POST/PUT /levels`, listar niveles, leer progreso, guardar puntuaciones, modelos de progreso con estrellas, puertos de hasher/token, AOP y OpenAPI/Swagger; diagrama de cuatro capas.
- Alinear `FitMove.rotationSteps`, tiempo de Fit, bandeja/racha de Lines, objetivos/bandeja de Sort, cliente auth/sync/audio según requisitos.

**Prioridad P2 — terminar antes de presentar:**
- README de **ambos repositorios en inglés** y estructura exigida (badges CI/tests/licencia, demo/capturas, arquitectura + imágenes embebidas, engine/extensibilidad, patrones, SOLID, AOP, tests, contribución, licencia).
- Diagramas fuente `.mmd` **y** imágenes `.svg/.png` de alta resolución embebidas.
- `AI_USAGE.md` en la **raíz de ambos repositorios**, ampliado con herramienta/modelo, tareas/prompts, cambios/validación humana, límites, errores corregidos, % estimado de código asistido y reflexión crítica. Actualmente versiones resumidas bajo `docs/`.
- Archivo `LICENSE` si el equipo determina licencia aplicable (no asignar una sin autorización).
- Eliminar del README notas internas sobre rutas locales y disponibilidad del asistente.
- Evidencias: capturas Android, comandos, resultados de pruebas, CI, documentación del despliegue.

La lista anterior refleja observaciones del compañero; **las referencias a secciones del enunciado deben cotejarse con la versión oficial** para identificar qué es estrictamente obligatorio.

## 6. Cronograma TURBO hasta el lunes 14 de diciembre
| Fechas | Objetivo / criterio de salida |
|---|---|
| **1–3 dic.** | Contratos + GameEngine + Strategy, sesiones, resultados de movimiento, copia/snapshot y pruebas; actualizar diagrama núcleo |
| **4–5 dic.** | Hexa Lines jugable con tablero e interacción móvil; puntuación y fin de partida |
| **6–8 dic.** | Fit, Sort y Merge en versiones mínimas jugables; Command/undo/redo, RNG inyectable; niveles según mínimos |
| **9–10 dic.** | Backend: casos de uso, auth, progreso, puntuación, niveles, validación y pruebas |
| **11 dic.** | Integración móvil/API, almacenamiento local, prueba Android, comunicación/error handling |
| **12 dic.** | Pruebas de integración, fallos, cobertura de patrones, determinismo y revisión SOLID |
| **13 dic.** | Diagramas alineados/exportados, README inglés, extensibilidad, AI usage, evidencia y ensayo |
| **14 dic.** | Congelar entregables, verificación final y entrega |

**Plan agresivo**. Backend, UI, documentos y motor deben solaparse por responsables si el equipo dispone de personas. Reservar tiempo de integración; no pasar todas las pruebas al último día.

## 7. Lo más importante AHORA — próximas 24–48 horas
1. **Frontend motor:** validar los 19 tests; completar `IGameRules`, `MoveResult`, `GameEngine` con estrategia falsa de prueba y manejo de movimientos inválidos; diseñar snapshot antes de mutar tablero.
2. **Arquitectura y UML:** corregir el diseño de ApplyMove→CommandHistory, la instanciación genérica y diagrama del núcleo; decidir interfaz de estados/eventos. No rehacer todos los diagramas antes de programar.
3. **Backend paralelo:** implementar dominio mínimo User/Progress/Level/Score y primeros puertos/casos de uso. Mantener API `/health` y CI.
4. **UI móvil:** preparar Android Studio/emulador o dispositivo; dibujar tablero reutilizable y conectarlo primero a Lines.
5. **Entrega/documentos:** crear checklist de rúbrica, abrir tareas/PRs, asignar responsables con evidencia verificable.
6. **Control:** hacer commits y PR pequeños; ejecución de `flutter analyze`, `flutter test`, `pnpm typecheck`, `pnpm test`, `pnpm build` antes de fusionar.

## 8. Distribución sugerida para el equipo
| Frente | Entregable inmediato | Dependencia |
|---|---|---|
| Motor/reglas | GameEngine + Strategy + tests | Contratos + snapshot |
| UI Flutter | Emulador Android, widget tablero, navegación Lines | Interfaz pública motor |
| Backend | Casos de uso/DTOs/puertos de progreso/auth/niveles | Contratos JSON acordados |
| Documentación/QA | Rúbrica, UML, README inglés, evidencias, CI | Código verificado |

Si no hay cuatro personas disponibles, priorizar **motor + un juego totalmente jugable + API mínima + evidencia**, y ampliar variantes de manera incremental según la rúbrica.

## 9. Estado real de repositorios y sincronización
- **Frontend `main`:** fusionada PR #1, contiene 11 tests iniciales y los UML existentes. Esta actualización propone subir **GameStatus + GameSession + 8 tests y este informe** mediante PR adicional. Antes de fusionar, revisar GitHub Actions.
- **Local Windows:** `C:\desarrollo\frontend`. Se observaron 19 tests aprobados (`+19 All tests passed`). El código nuevo se preparó a partir del material exacto trabajado en conversación; **no se puede certificar que incluya otros cambios locales no compartidos**.
- **Backend `main`:** Express starter y `GET /health`, CI verde tras dos arreglos de configuración. **No** contiene todavía persistencia, auth, ranking ni niveles funcionales.
- **Siguiente sincronización local:** después de fusionar PR nueva, ejecutar desde frontend `git status` y `git pull --ff-only origin main` en rama `main` y árbol limpio; **no sobrescribir los archivos sin revisar**.

## 10. Definición de terminado (Definition of Done)
Para declarar una historia terminada: comportamiento observable, tests con nombre exigido, `flutter analyze` / `pnpm typecheck` limpio, CI verde, vínculo a RF, UML actualizado si cambia contrato, README/uso de IA ajustados si corresponde, evidencia demostrable y PR revisada. **No contar como implementado lo dibujado únicamente en UML.**

**Próxima reunión:** priorizar contratos del motor, criterios de la primera partida jugable, responsables por frente y preguntas abiertas del profesor.
