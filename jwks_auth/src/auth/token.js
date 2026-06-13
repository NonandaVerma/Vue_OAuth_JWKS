// Got from AuthO after proper authentication (inside CallbackView page)

// let accessToken = null;
let opaqueToken = null;
let tokenExpiry = null;

export function setToken(token, expiresInSeconds = 0) {
  opaqueToken = token;
  tokenExpiry = expiresInSeconds ? Date.now() + expiresInSeconds * 1000 : null;
}

export function getToken() {
  if (!opaqueToken) return null;

  if (tokenExpiry && Date.now() > tokenExpiry) {
    clearToken();
    return null;
  }
  return opaqueToken;
}

export function clearToken() {
  opaqueToken = null;
  tokenExpiry = null;
}

export function isAuthenticated() {
  return !!getToken();
}
