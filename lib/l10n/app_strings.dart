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
  String get arcadeEdition =>
      _isEs ? 'EDICIÓN ARCADE SYNTHWAVE' : 'SYNTHWAVE ARCADE EDITION';
  String get pressToStart =>
      _isEs ? 'PULSA PARA INICIAR' : 'PRESS TO START';
  String get tapAnywhereHint =>
      _isEs ? 'Toca en cualquier lugar o pulsa Iniciar' : 'Tap anywhere or press Start';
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
  String get goals => _isEs ? 'Metas' : 'Goals';
  String get undo => _isEs ? 'Deshacer' : 'Undo';
  String get redo => _isEs ? 'Rehacer' : 'Redo';
  String get pause => _isEs ? 'Pausar' : 'Pause';
  String get resume => _isEs ? 'Reanudar' : 'Resume';
  String get restart => _isEs ? 'Reiniciar' : 'Restart';
  String get retry => _isEs ? 'Reintentar' : 'Retry';
  String get backToMenu => _isEs ? 'Menú' : 'Menu';
  String get nextLevel => _isEs ? 'Siguiente nivel' : 'Next Level';
  String get levels => _isEs ? 'Niveles' : 'Levels';
  String get level => _isEs ? 'Nivel' : 'Level';
  String get moves => _isEs ? 'Movimientos' : 'Moves';
  String get time => _isEs ? 'Tiempo' : 'Time';
  String get piecesLeft => _isEs ? 'Piezas' : 'Pieces';
  String get rotateLeft => _isEs ? 'Rotar -60°' : 'Rotate -60°';
  String get rotateRight => _isEs ? 'Rotar +60°' : 'Rotate +60°';
  String get lockedLabel => _isEs ? 'Bloqueado' : 'Locked';
  String get pausedMessage =>
      _isEs ? 'Partida en pausa' : 'Game paused';
  String get trayHint => _isEs
      ? 'Arrastra una pieza al tablero (o toca para colocar)'
      : 'Drag a piece onto the board (or tap to place)';
  String get fitHint => _isEs
      ? 'Arrastra o toca para encajar · Toca una pieza puesta para retirarla'
      : 'Drag or tap to fit · Tap a placed piece to remove it';
  String get sortHint => _isEs
      ? 'Arrastra o toca una celda vacía · 10 fichas iguales limpian la pila'
      : 'Drag or tap an empty cell · 10 matching tiles clear the stack';
  String get mergeHint => _isEs
      ? 'Desliza en el tablero o usa las flechas en 6 direcciones'
      : 'Swipe on the board or use the 6 direction buttons';

  String get victoryTitle => _isEs ? '¡Victoria!' : 'Victory!';
  String get victoryMessage => _isEs
      ? 'Has alcanzado la ficha objetivo.'
      : 'You reached the target tile!';
  String get fitVictoryMessage => _isEs
      ? '¡Nivel completado con encaje exacto!'
      : 'Level solved with an exact fit!';
  String get sortVictoryMessage => _isEs
      ? '¡Todas las metas de pilas completadas!'
      : 'All stack goals completed!';
  String get sortGameOverMessage => _isEs
      ? 'El tablero está lleno y no quedan movimientos válidos.'
      : 'The board is full with no valid moves left.';
  String get gameOverTitle => _isEs ? 'Fin de partida' : 'Game Over';
  String get gameOverMessage => _isEs
      ? 'No quedan movimientos válidos.'
      : 'No valid moves remain.';

  String get account => _isEs ? 'Cuenta' : 'Account';
  String get login => _isEs ? 'Iniciar sesión' : 'Log in';
  String get register => _isEs ? 'Registrarse' : 'Register';
  String get logout => _isEs ? 'Cerrar sesión' : 'Log out';
  String get continueAsGuest =>
      _isEs ? 'Continuar como invitado' : 'Continue as Guest';
  String get guestMode => _isEs ? 'Modo invitado' : 'Guest mode';
  String get signedInAs => _isEs ? 'Conectado como' : 'Signed in as';
  String get emailLabel => _isEs ? 'Correo electrónico' : 'Email';
  String get passwordLabel => _isEs ? 'Contraseña' : 'Password';
  String get usernameLabel => _isEs ? 'Nombre de usuario' : 'Username';
  String get usernameHint => _isEs
      ? 'De 3 a 20 letras ASCII, d\u00edgitos o guiones bajos'
      : '3 to 20 ASCII letters, digits, or underscores';
  String get usernameTaken => _isEs
      ? 'Ese nombre de usuario ya est\u00e1 en uso.'
      : 'That username is already taken.';
  String get emailTaken => _isEs
      ? 'Ese correo ya est\u00e1 registrado.'
      : 'That email is already registered.';
  String get invalidAuthRequest => _isEs
      ? 'Revisa los datos ingresados.'
      : 'Check the information you entered.';
  String get authConflict => _isEs
      ? 'Ya existe una cuenta con esos datos.'
      : 'An account already exists with those details.';

  String get passwordHint =>
      _isEs ? 'Mínimo 8 caracteres' : 'At least 8 characters';
  String get authSubtitle => _isEs
      ? 'Sincroniza tu progreso y compite en el ranking global'
      : 'Sync your progress and compete on global leaderboards';

  String get leaderboard => _isEs ? 'Ranking' : 'Leaderboard';
  String get allLevels => _isEs ? 'Global' : 'All';
  String get emptyLeaderboard => _isEs
      ? 'Aún no hay puntuaciones registradas.'
      : 'No scores recorded yet.';
  String get leaderboardLoadError => _isEs
      ? 'No se pudo cargar el ranking.'
      : 'Could not load leaderboard.';
  String get pointsLabel => 'pts';
}
