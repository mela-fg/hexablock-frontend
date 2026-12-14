# UC-053 — Sync Remote Progress & Leaderboard Scores

- **ID:** `UC-053`
- **Linked Requirements:** `FR-044`, `FR-048`, `FR-054`, `NFR-007`
- **Primary Entities:** `SyncProgressUseCase`, `FetchRemoteProgressUseCase`, `SubmitScoreUseCase`, `GetLeaderboardUseCase`, `PlayerProgress`, `SyncResult`, `ScoreSubmission`, `LeaderboardQuery`, `LeaderboardEntry`, `IProgressSyncGateway`, `ILeaderboardGateway`, `ISessionStore`
- **Actor:** Player / `GameViewModel`

## Preconditions
- `IProgressSyncGateway`, `ILeaderboardGateway`, and `ISessionStore` ports are wired.

## Main Success Flow — Sync Progress (`FR-044`)
1. At match end, the caller invokes `SyncProgressUseCase.execute(progress)`.
2. The use case checks `session = await _sessionStore.getSession()`.
3. When `session != null`, it calls `IProgressSyncGateway.upsert(progress, session.accessToken)` and returns `SyncResult(synced: true, syncedAt: ...)`.

## Main Success Flow — Fetch Remote Progress
1. The caller invokes `FetchRemoteProgressUseCase.execute(gameId)`.
2. The use case validates non-blank `gameId` and checks `session = await _sessionStore.getSession()`.
3. When `session != null`, it calls `IProgressSyncGateway.fetch(gameId, session.accessToken)` and returns `PlayerProgress?`.

## Main Success Flow — Submit Score & Query Leaderboard (`FR-048`)
1. `SubmitScoreUseCase.execute(ScoreSubmission(gameId, score, levelId?))` validates non-blank `gameId` and `score >= 0`, checks `session = await _sessionStore.getSession()`, and calls `ILeaderboardGateway.submitScore(request, session.accessToken)`.
2. `GetLeaderboardUseCase.execute(LeaderboardQuery(gameId, levelId?))` validates non-blank `gameId` and returns `ILeaderboardGateway.getTop(gameId: gameId, levelId: levelId)`.

3. The HTTP adapter maps each required `username` to the visible player label. The client retains `userId` for identity and uses the order delivered by the backend.

## Alternative Flows
- **A1 (Guest User on Progress Sync — `FR-044`):** If `session == null`, `SyncProgressUseCase` does **not** throw; it returns `SyncResult(synced: false, syncedAt: DateTime.now().toUtc(), errorMessage: 'Guest session: remote sync skipped.')`.
- **A2 (Guest User on Remote Fetch):** If `session == null`, `FetchRemoteProgressUseCase` returns `null` without calling the gateway.

## Error Handling
- **E1 (Invalid Input):** Blank `gameId` (in `FetchRemoteProgressUseCase`, `SubmitScoreUseCase`, `GetLeaderboardUseCase`) or negative `score` (`score < 0` in `SubmitScoreUseCase`) throws `ArgumentError`.
- **E2 (Unauthenticated Score Submission):** Calling `SubmitScoreUseCase` with `session == null` throws `StateError('Authentication is required before submitting a score.')`.

## Postconditions
- Logged-in users synchronize progress and submit scores using their active JWT `accessToken`.
- Guest users experience seamless offline play with graceful sync skip.

## Business Rules
- `gameId` is a mandatory non-blank dimension on every sync, fetch, leaderboard query, and score submission (`C-013`).
- `SubmitScoreUseCase` requires an authenticated session (`NFR-007`), whereas `SyncProgressUseCase` gracefully skips for guests (`FR-044`).

## Verification Criteria
- `test/application/remote_use_cases_test.dart` & `test/application/use_cases_gwt_test.dart` (`SyncProgressUseCaseApiTest`, `FetchRemoteProgressUseCaseApiTest`, `SubmitScoreUseCaseApiTest`, `GetLeaderboardUseCaseApiTest`).
