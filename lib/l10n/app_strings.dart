/// Supported UI languages (minimum required: English and Spanish).
enum AppLanguage { en, es }

/// Centralized bilingual strings for Home, Settings, and playable variants.
final class AppStrings {
  const AppStrings._(this.language);

  factory AppStrings.of(AppLanguage language) => AppStrings._(language);

  final AppLanguage language;

  bool get _isEs => language == AppLanguage.es;

  String get appTitle => 'HexaBlock Suite';
  String get subtitle =>
      _isEs ? 'Cuatro juegos, un solo motor' : 'Four games, one single engine';
  String get settings => _isEs ? 'Ajustes' : 'Settings';
  String get languageLabel => _isEs ? 'Idioma' : 'Language';
  String get audioMutedLabel =>
      _isEs ? 'Silenciar sonido' : 'Mute audio';
  String get audioMutedHint => _isEs
      ? 'Activa o desactiva efectos de sonido y música'
      : 'Toggle sound effects and background music';

  String get playLabel => _isEs ? 'Jugar' : 'Play';
  String get comingSoon =>
      _isEs ? 'Próximamente (en desarrollo)' : 'Coming soon (in progress)';

  String get hexaLinesTitle => 'Hexa Lines';
  String get hexaLinesDesc => _isEs
      ? 'Tablero radio 4 · Bandeja de 3 piezas · Limpia en 3 ejes'
      : 'Radius-4 board · 3-piece tray · Clear lines in 3 axes';

  String get hexaFitTitle => 'Hexa Fit';
  String get hexaFitDesc => _isEs
      ? 'Niveles de encaje exacto · Rotación 60° · Undo ilimitado'
      : 'Exact-fit levels · 60° rotation · Unlimited undo/redo';

  String get hexaSortTitle => 'Hexa Sort';
  String get hexaSortDesc => _isEs
      ? 'Pilas de colores · Transferencia en cascada'
      : 'Color stacks · Cascade transfers · Goal clearing';

  String get hexaMergeTitle => 'Hexa Merge';
  String get hexaMergeDesc => _isEs
      ? 'Desliza en 6 direcciones · Fusiona hasta 2048'
      : '6-direction slide · Merge powers of 2 up to 2048';

  String get score => _isEs ? 'Puntaje' : 'Score';
  String get best => _isEs ? 'Récord' : 'Best';
  String get combo => 'Combo';
  String get streak => _isEs ? 'Racha' : 'Streak';
  String get target => _isEs ? 'Meta' : 'Target';
  String get undo => _isEs ? 'Deshacer' : 'Undo';
  String get restart => _isEs ? 'Reiniciar' : 'Restart';
  String get retry => _isEs ? 'Reintentar' : 'Retry';
  String get backToMenu => _isEs ? 'Menú' : 'Menu';
  String get trayHint => _isEs
      ? 'Arrastra una pieza al tablero (o toca para colocar)'
      : 'Drag a piece onto the board (or tap to place)';
  String get mergeHint => _isEs
      ? 'Desliza en el tablero o usa las flechas en 6 direcciones'
      : 'Swipe on the board or use the 6 direction buttons';

  String get victoryTitle => _isEs ? '¡Victoria!' : 'Victory!';
  String get victoryMessage => _isEs
      ? 'Has alcanzado la ficha objetivo.'
      : 'You reached the target tile!';
  String get gameOverTitle => _isEs ? 'Fin de partida' : 'Game Over';
  String get gameOverMessage => _isEs
      ? 'No quedan movimientos válidos.'
      : 'No valid moves remain.';
}
