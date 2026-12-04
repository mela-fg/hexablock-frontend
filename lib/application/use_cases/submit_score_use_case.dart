import '../i_use_case.dart';
import '../models/score_submission.dart';
import '../ports/i_leaderboard_gateway.dart';
import '../ports/i_session_store.dart';

/// Submits a variant score to the global leaderboard using the active JWT session.
final class SubmitScoreUseCase implements IUseCase<ScoreSubmission, void> {
  SubmitScoreUseCase({
    required ILeaderboardGateway gateway,
    required ISessionStore sessionStore,
  })  : _gateway = gateway,
        _sessionStore = sessionStore;

  final ILeaderboardGateway _gateway;
  final ISessionStore _sessionStore;

  @override
  Future<void> execute(ScoreSubmission request) async {
    final session = await _sessionStore.getSession();
    if (session == null) {
      throw StateError('Authentication is required before submitting a score.');
    }
    return _gateway.submitScore(request, session.accessToken);
  }
}
