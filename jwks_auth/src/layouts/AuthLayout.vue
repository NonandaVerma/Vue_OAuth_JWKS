<script setup>
import { isAuthenticated } from "@/auth/token";
import { onMounted } from "vue";
import { useRouter } from "vue-router";

const router = useRouter();
onMounted(() => {
  if (isAuthenticated() && router.currentRoute.value.path === "/") {
    router.replace("/profile");
  }
});

const loginWithIdP = () => {
  const domain = import.meta.env.VITE_AUTH0_DOMAIN;
  const clientId = import.meta.env.VITE_AUTH0_CLIENT_ID;
  const redirectUri = import.meta.env.VITE_AUTH0_REDIRECT_URI;
  const audience = import.meta.env.VITE_AUTH0_AUDIENCE;

  window.location.href =
    `https://${domain}/authorize` +
    `?response_type=token` +
    `&client_id=${clientId}` +
    `&redirect_uri=${encodeURIComponent(redirectUri)}` +
    `&scope=openid profile email` +
    `&audience=${encodeURIComponent(audience)}`;
    // + `&prompt=login` <-- for dev testing to get new login window everytime (if removed & u r already registered then ur ui changes directly to show u ur registred mail bcz auth0 session wasnt clearing out earlier -- now logout also clears the session from auth0 as well as our application hence no longer required)
};
</script>

<template>
  <div class="container-fluid min-vh-100">
    <div class="row min-vh-100">
      <div class="col-12 d-flex justify-content-center align-items-center auth-intro">
        <div class="p-5 text-center">
          <h1 class="fw-bold">JWT & JWKS Authentication Manager</h1>
          <p class="fs-4 mt-4">
            Authenticate users using <b>OAuth 2.0</b> and <b>OpenID Connect</b>.
          </p>
          <p class="fs-5 mt-4">
            Validate JWTs via JWKS, protect ColdBox APIs, and securely authorize Vue.js applications
            with role- and scope-based access control.
          </p>

          <div class="d-flex justify-content-center align-items-center gap-3">
            <button class="btn btn-light text-dark px-4" @click="loginWithIdP">
              Login or Register with <b>Auth0 Identity Provider</b>
            </button>
          </div>
        </div>
      </div>

      <!-- <div class="col-12 col-lg-5 d-flex justify-content-center align-items-center bg-dark">
        <RouterView />
      </div> -->
    </div>
  </div>
</template>

<style scoped>
.auth-intro {
  background: linear-gradient(135deg, #0d8137, #0b9c40);
  color: #ffffff;
}
</style>
