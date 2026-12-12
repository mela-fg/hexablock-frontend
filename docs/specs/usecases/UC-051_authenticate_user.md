# UC-051 — Authenticate User (Register, Login, Session Check & Logout)

- **ID:** `UC-051`
- **Linked Requirements:** `FR-038`, `NFR-007`
- **Primary Entities:** `RegisterUserUseCase`, `LoginUseCase`, `GetAuthSessionUseCase`, `LogoutUseCase`, `AuthCredentials`, `AuthSession`, `IAuthGateway`, `ISessionStore`
- **Actor:** Player

## Preconditions
- `IAuthGateway` and `ISessionStore` ports are wired.

## Main Success Flow — Register
1. The player submits `AuthCredentials(email, password)` to `RegisterUserUseCase.execute(credentials)`.
2. `credentials.validateForRegistration()` verifies non-blank `email`, non-blank `password`, and `password.length >= 8` (matching `hexablock-backend` `FR-045`).
3. `IAuthGateway.register(credentials)` returns an authenticated `AuthSession(userId, email, accessToken)`.
4. `ISessionStore.saveSession(session)` persists the JWT session locally.
5. The use case returns `session`.

## Main Success Flow — Login
1. The player submits `AuthCredentials(email, password)` to `LoginUseCase.execute(credentials)`.
2. `credentials.validate()` verifies non-blank `email` and `password`.
3. `IAuthGateway.login(credentials)` returns `AuthSession`.
4. `ISessionStore.saveSession(session)` persists the session and returns `session`.

## Main Success Flow — Startup Session Check & Logout
1. On launch, `GetAuthSessionUseCase.execute(NoParams())` returns `ISessionStore.getSession()` (`AuthSession?` — `null` indicates guest mode).
2. On logout, `LogoutUseCase.execute(NoParams())` invokes `ISessionStore.clearSession()`.

## Alternative Flows
- **A1 (Guest Mode):** If the player skips authentication or logs out, `GetAuthSessionUseCase` returns `null` and all offline gameplay + local persistence (`UC-052`) continue working normally.

## Error Handling
- **E1 (Invalid Credentials Input):** Blank email/password throws `ArgumentError`; registration password `< 8` characters throws `ArgumentError`.
- **E2 (Gateway Failure / 401 / 409):** Auth errors from `IAuthGateway` propagate without overwriting the local session store.

## Postconditions
- After successful register/login, `ISessionStore.getSession()` returns the active JWT `AuthSession`.
- After logout, `ISessionStore.getSession()` returns `null`.

## Business Rules
- Registration password minimum length is **8 characters** to stay consistent with `hexablock-backend`'s `RegisterUserUseCase`.
- JWT tokens must never be logged in plaintext or committed to source control (`NFR-007`).

## Verification Criteria
- `test/application/remote_use_cases_test.dart` & `test/application/use_cases_gwt_test.dart` (`RegisterUserUseCaseApiTest`, `GetAuthSessionUseCaseApiTest`, `LogoutUseCaseApiTest`).
