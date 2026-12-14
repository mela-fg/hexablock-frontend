# UC-051 — Authenticate User (Register, Login, Session Check & Logout)

- **ID:** `UC-051`
- **Linked Requirements:** `FR-038`, `FR-054`, `NFR-007`
- **Primary Entities:** `RegisterUserUseCase`, `LoginUseCase`, `GetAuthSessionUseCase`, `LogoutUseCase`, `AuthCredentials`, `RegistrationCredentials`, `AuthSession`, `IAuthGateway`, `ISessionStore`
- **Actor:** Player

## Preconditions
- `IAuthGateway` and `ISessionStore` ports are wired.

## Main Success Flow — Register
1. The player submits `RegistrationCredentials(email, password, username)` to `RegisterUserUseCase.execute(credentials)`.
2. The use case validates email and password, then requires 3 to 20 ASCII letters, digits, or underscores in the trimmed username and lowercases it before submission.
3. `IAuthGateway.register(credentials)` returns an authenticated `AuthSession(userId, email, username, accessToken)`.
4. `ISessionStore.saveSession(session)` persists the JWT session locally.
5. The use case returns `session`.

## Main Success Flow — Login
1. The player submits `AuthCredentials(email, password)` to `LoginUseCase.execute(credentials)`.
2. `credentials.validate()` verifies non-blank `email` and `password`.
3. `IAuthGateway.login(credentials)` returns `AuthSession` including the server-provided username.
4. `ISessionStore.saveSession(session)` persists the session and returns `session`.

## Main Success Flow — Startup Session Check & Logout
1. On launch, `GetAuthSessionUseCase.execute(NoParams())` returns `ISessionStore.getSession()` (`AuthSession?` — `null` indicates guest mode).
2. The arcade title screen opens Home when the player presses Start. Home presents the restored account using its username or localized legacy label.
3. On logout, `LogoutUseCase.execute(NoParams())` invokes `ISessionStore.clearSession()`.

## Alternative Flows
- **A1 (Guest Mode):** If the player skips authentication or logs out, `GetAuthSessionUseCase` returns `null` and all offline gameplay + local persistence (`UC-052`) continue working normally.

- **A2 (Legacy Session):** A saved session without username is restored with its UUID, email and token. Home and the account card display the localized Account label for legacy sessions and Guest mode for unauthenticated players. A later successful login stores the username.

## Error Handling
- **E1 (Invalid Credentials Input):** Blank email/password throws `ArgumentError`; registration password `< 8` characters throws `ArgumentError`. Invalid username input is rejected locally.
- **E2 (Gateway Failure / 401 / 409):** Auth errors propagate without overwriting local storage. HTTP 400 displays a localized invalid-request message. HTTP 409 displays a localized username or email conflict, or a generic conflict for an unknown reason.

## Postconditions
- Home and the account card display the authenticated username when available.
- After successful register/login, `ISessionStore.getSession()` returns the active JWT `AuthSession`.
- After logout, `ISessionStore.getSession()` returns `null`.

## Business Rules
- Registration password minimum length is **8 characters** to stay consistent with `hexablock-backend`'s `RegisterUserUseCase`.
- JWT tokens must never be logged in plaintext or committed to source control (`NFR-007`).

## Verification Criteria
- `test/application/remote_use_cases_test.dart` & `test/application/use_cases_gwt_test.dart` (`RegisterUserUseCaseApiTest`, `GetAuthSessionUseCaseApiTest`, `LogoutUseCaseApiTest`).
