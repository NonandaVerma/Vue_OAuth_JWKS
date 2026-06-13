# JWKS Backend Auth (ColdBox Application)

This repository contains the backend API for the Vue JWKS Auth Access Token project. It is built using [ColdBox](https://coldbox.ortusbooks.com/), a modern MVC framework for CFML (ColdFusion/Lucee).

This backend implements a **hybrid authentication architecture** combining **Auth0 JSON Web Tokens (JWT)** for initial identity verification and **Opaque Tokens** for maintaining stateful, secure API sessions.

## 🏗 Architecture & Flow

The application is structured around ColdBox's MVC architecture. The core request flow involves routing, interception, and handling.

### 1. Routing (`config/Router.cfc`)
The router defines the API endpoints and directs traffic to the appropriate handlers. 
Key endpoints include:
*   `GET /api/echo`: A public endpoint to test basic connectivity.
*   `GET /api/jwks`: A local JWKS (JSON Web Key Set) endpoint. It dynamically merges authentic public keys from Auth0 with locally generated noise keys and shuffles them to obscure the actual keys used for validation.
*   `POST /api/identity/token`: The bootstrap endpoint. It accepts an Auth0 JWT, validates it, creates a local session, and issues an Opaque Token.
*   `GET /api/identity/profile`: A protected endpoint that requires a valid Opaque Token to retrieve user details.
*   `POST /api/identity/logout`: Invalidates the current Opaque Token session and returns the Auth0 logout URL.

### 2. Interceptors (Middleware)
Interceptors fire on specific application events (like `preProcess` for incoming requests) to inspect, modify, or reject traffic.
*   **`CORS.cfc`**: Manages Cross-Origin Resource Sharing headers, allowing the Vue frontend to communicate with this API.
*   **`TokenClassifier.cfc`**: Inspects the `Authorization: Bearer` header on incoming requests. It determines whether the provided token is a `JWT` (identified by its 3-part structure) or an `OPAQUE` token and stores this classification in the Private Request Collection (`prc.auth`) for downstream use.
*   **`OpaqueAuthInterceptor.cfc`**: Enforces security on specific routes (like `/api/identity/profile` and `/api/identity/logout`). It checks the classification made by `TokenClassifier`. If a request to a protected session route attempts to use a JWT instead of an Opaque token, it will be denied (401 Unauthorized).

### 3. Global Security (cbsecurity Module)
The application leverages the [cbsecurity](https://coldbox-security.ortusbooks.com/) module to provide a robust firewall.
*   **Firewall Rules:** Configured in `config/modules/cbsecurity.cfc`, the firewall intercepts incoming requests and enforces security rules globally. 
*   **Route Protection:** It defines explicit whitelists for public routes (like `/api/echo`, `/api/jwks`, and `/api/identity/token`) while enforcing a global secure rule (`^/api/.*`) that blocks unauthenticated access to all other API endpoints.
*   **Engine-Specific Behavior:** On Adobe ColdFusion, cbsecurity can also handle automated JWT validation via the `JwtAuthValidator`. On Lucee, this backend handles JWT validation manually within the handler to bypass specific engine limitations.

### 4. Request Lifecycle & Authentication Flow

1.  **Frontend Login:** The Vue frontend authenticates a user via Auth0 and receives a JWT (Access Token).
2.  **Token Exchange:** The frontend sends a `POST` request to `/api/identity/token` with the Auth0 JWT in the Authorization header.
3.  **Validation (Handler Level):** 
    *   The `api.UserIdentity.post` handler manually verifies the JWT signature using the `RS256` algorithm and the public keys fetched from the local JWKS endpoint (which originally sources from Auth0). 
    *   It checks the `issuer`, `audience`, and `expiration` claims.
    *   *(Note: Manual validation is utilized specifically to support Lucee's engine constraints with Base64URL and JWKS).*
4.  **Session Creation:** Upon successful JWT validation, the `UserService` ensures the user exists in the local database. The `SessionService` then generates a secure, random **Opaque Token**, stores it in the database with an expiration time, and returns it to the client.
5.  **Subsequent Requests:** The frontend stores the Opaque Token and uses it for all subsequent API calls (e.g., fetching the profile).
6.  **Opaque Verification:** When a request hits `/api/identity/profile`:
    *   The `TokenClassifier` identifies the token as `OPAQUE`.
    *   The `OpaqueAuthInterceptor` allows the request to proceed.
    *   The `api.UserIdentity.profile` handler looks up the Opaque Token in the database. If valid and not expired, it returns the user's data and permissions.
7.  **Logout:** A request to `/api/identity/logout` revokes the Opaque token in the database, effectively terminating the session on the backend, and provides the URL to perform a global logout on Auth0.

## 🚀 Setup & Installation

### Requirements
*   [CommandBox](https://commandbox.ortusbooks.com/) for local development and package management.
*   Database (MySQL configured in `config/Coldbox.cfc` under `jwks_auth`).
*   An Auth0 tenant setup with an API and application.
* cbsecurity module

### Installation
1. Navigate to the backend directory:
   ```bash
   cd jwks_backend_auth
   ```
2. Install dependencies via CommandBox:
   ```bash
   box install
   ```
3. Set up your `.env` file (copy from `.env.example` if available) and populate the required variables:
   ```env
   AUTH0_ISSUER=https://your-tenant.us.auth0.com/
   AUTH0_AUDIENCE=your-api-audience
   AUTH0_CLIENT_ID=your-client-id
   AUTH0_LOGOUT_URL=https://your-tenant.us.auth0.com/v2/logout
   LOCAL_JWKS_URL=http://your-local-url/api/jwks
   FRONTEND_BASE_URL=http://localhost:5173
   ```
4. Start the server using CommandBox:
   ```bash
   box start
   ```

## 🔒 Security Highlights
*   **Token Obfuscation:** The `/api/jwks` endpoint enhances security by shuffling genuine public keys with randomly generated noise keys.
*   **Opaque Sessions:** By immediately exchanging the JWT for an Opaque Token, the backend gains the ability to instantly revoke a user's session from the database, a feature difficult to achieve with stateless JWTs.
*   **Strict Routing Validation:** The `OpaqueAuthInterceptor` prevents JWTs from being misused on endpoints meant only for established Opaque Token sessions.
