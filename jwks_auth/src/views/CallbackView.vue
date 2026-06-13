<script setup>
import { onMounted } from "vue";
import { useRouter } from "vue-router";
import { setToken } from "@/auth/token";
import jwtBootstrap from "@/api/jwtBootstrap";

const router = useRouter();

onMounted(async () => {
  const hash = new URLSearchParams(window.location.hash.substring(1));
  const auth0Token = hash.get("access_token");

  if (!auth0Token) {
    router.replace("/authError");
    return;
  }

  try {
    // Call bootstrap API
    const res = await jwtBootstrap.post(
      "/identity/token",
      {},
      { headers: { Authorization: `Bearer ${auth0Token}` } },
    );

    console.log(res, "callback res");

    setToken(res.data.ACCESS_TOKEN, 8 * 60 * 60); // Store OPAQUE token (NOT Auth0 JWT)

    window.history.replaceState({}, document.title, "/callback"); // Remove token from URL
    router.replace("/profile");
  } catch (e) {
    console.log(e, "error in catch");
    const res = e.response;
    console.log(res, "response");

    router.replace({
      path: "/authError",
      query: {
        statusCode: res?.data?.STATUSCODE || res?.STATUS || 401,
        status: res?.data?.status || "authentication_failed",
        error: res?.data?.ERROR || "Authentication failed",
        detail: res?.data?.DETAIL || "",
        type: res?.data?.TYPE || "AuthError",
      },
    });
    // console.error("Bootstrap failed", e);
    // router.replace("/");
  }
});
</script>

<template>
  <div class="loaderOuter">
    <div class="loaderCard">
      <div class="spinner"></div>
      <h2 class="mt-4">Signing you in…</h2>
      <p class="mt-2">Please wait while we securely authenticate you using OAuth 2.0 and JWKS.</p>
    </div>
  </div>
</template>

<style scoped>
.loaderOuter {
  min-height: 100vh;
  background: #020617;
  display: flex;
  justify-content: center;
  align-items: center;
  text-align: center;
  color: #ffffff;
  padding: 1rem;
}

.loaderCard {
  max-width: 480px;
  width: 100%;
  padding: 2.5rem 2rem;
}

.spinner {
  width: 70px;
  height: 70px;
  margin: 0 auto;
  border-radius: 50%;
  border: 5px solid rgba(34, 197, 94, 0.25);
  border-top-color: #22c55e;
  animation: spin 0.9s linear infinite;
}

h2 {
  font-weight: 700;
  animation: fadeUp 0.6s ease-out forwards;
}

p {
  color: #a7f3d0;
  animation: fadeUp 0.6s ease-out forwards;
  animation-delay: 0.15s;
}

/* Animations */
@keyframes spin {
  to {
    transform: rotate(360deg);
  }
}

@keyframes fadeUp {
  from {
    opacity: 0;
    transform: translateY(10px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}
</style>
