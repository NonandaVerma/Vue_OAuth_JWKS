# Vue JWKS Auth Access Token

This repository represents the frontend of the Vue + ColdBox Hybrid Authentication project. It is built using **Vue.js 3** and **Vite**, and serves as the user-facing application that orchestrates identity verification via Auth0 and maintains secure, stateful sessions with the ColdBox API.

## 🚀 Full Project Overview

This project is a complete **Full-Stack Hybrid Authentication Boilerplate**. It demonstrates how to combine the stateless, secure identity provision of **Auth0 (JWT)** with the stateful, easily revocable security of **Opaque Tokens** on a backend server. 

### Why Hybrid Auth?
1. **Identity Offloading**: Auth0 handles the complex UI and security of user registration, login, password resets, and multi-factor authentication.
2. **Backend Control**: By immediately exchanging the Auth0 JWT for an Opaque Token, the backend gains the ability to easily track, manage, and instantly revoke user sessions—something that is notoriously difficult to achieve using stateless JWTs alone.
3. **Security**: The frontend never stores the sensitive Auth0 JWT. It only temporarily holds the Opaque token in memory, eliminating XSS vulnerabilities associated with `localStorage` token persistence.

---

## 🎨 Frontend Architecture

The frontend is a modern Vue 3 Single Page Application (SPA) designed to seamlessly hand off authentication to Auth0 and negotiate the token exchange with the ColdBox backend.

### Core Modules & Flow

#### 1. Authentication Trigger (`src/layouts/AuthLayout.vue`)
The entry point of the app. Clicking "Login" bypasses local forms and directly redirects the user to the Auth0 Universal Login page using the OAuth 2.0 Implicit/SPA flow (`response_type=token`).

#### 2. The Callback & Exchange (`src/views/CallbackView.vue` & `src/api/jwtBootstrap.js`)
* Once authenticated, Auth0 redirects the user back to the `/callback` route, passing the JWT Access Token in the URL hash.
* The `CallbackView` immediately grabs this JWT and uses the `jwtBootstrap.js` axios instance to POST it to the ColdBox backend (`/api/identity/token`).
* If the backend validates the JWT (using the JWKS keys), it returns a newly generated **Opaque Token**.
* The URL hash is wiped to prevent token leakage.

#### 3. Token Management (`src/auth/token.js`)
Instead of risky `localStorage`, the frontend manages the Opaque Token purely in memory (closure variables). The `token.js` file handles storing, retrieving, and clearing the token, as well as enforcing local expiration times.

#### 4. API Communication (`src/api/http.js`)
All standard API calls to the backend use this Axios instance. It includes an interceptor that automatically retrieves the Opaque Token from `token.js` and injects it into the `Authorization: Bearer` header. It also handles global 401 Unauthorized responses by clearing the local session.

#### 5. Routing & Protection (`src/router/index.js`)
Vue Router defines the application pages. It utilizes a global `beforeEach` navigation guard to protect sensitive routes (like `/profile`). If a user attempts to navigate to a protected route without a valid token in `token.js`, they are forced back to the authentication screen.

---

## 🛠 Tech Stack

*   **Framework**: Vue.js 3 (Composition API)
*   **Build Tool**: Vite
*   **Routing**: Vue Router 4
*   **State Management**: Pinia
*   **HTTP Client**: Axios
*   **Styling**: Bootstrap 5 + Vanilla CSS

---

## ⚙️ Setup & Installation

### Requirements
*   Node.js (v20+ recommended)
*   An Auth0 Tenant configured for a Single Page Application.
*   The ColdBox Backend up and running.

### Installation

1. Navigate to the frontend directory:
   ```bash
   cd jwks_auth
   ```

2. Install dependencies:
   ```bash
   npm install
   ```

3. Configure your Environment Variables:
   Create a `.env` file in the root of the `jwks_auth` directory (copy from `.env.example` if available) and add your Auth0 credentials:
   ```env
   VITE_AUTH0_DOMAIN=your-tenant.us.auth0.com
   VITE_AUTH0_CLIENT_ID=your-client-id
   VITE_AUTH0_REDIRECT_URI=http://localhost:5173/callback
   VITE_AUTH0_AUDIENCE=your-api-audience
   ```

4. Start the development server:
   ```bash
   npm run dev
   ```

The application will start (typically on `http://localhost:5173`). Navigate to this URL to trigger the authentication flow!