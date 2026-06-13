<script setup>
import { useRoute, useRouter } from "vue-router";

const route = useRoute();
const router = useRouter();

const statusCode = route.query.statusCode || 401;
const status = route.query.status || "Authentication Failed";
const error = route.query.error || "Unknown authentication error";
const detail = route.query.detail || "";
const type = route.query.type || "AuthError";

const isWarning = type === "AuthError";
</script>

<template>
  <div class="errorOuter">
    <div class="errorCard">
      <h1 :class="isWarning ? 'text-warning' : 'text-danger'">{{ statusCode }} – {{ status }}</h1>

      <p class="mt-3 fw-bold fs-3">Reason : {{ error }}</p>

      <p v-if="detail" class="mt-2 text-muted">
        {{ detail }}
      </p>

      <button
        class="btn mt-4"
        :class="isWarning ? 'btn-warning' : 'btn-danger'"
        @click="router.replace('/')"
      >
        Back to Login
      </button>
    </div>
  </div>
</template>

<style scoped>
.errorOuter {
  min-height: 100vh;
  background: #020617;
  display: flex;
  justify-content: center;
  align-items: center;
  color: white;
}
.errorCard {
  max-width: 520px;
  text-align: center;
}
.text-warning {
  color: #facc15;
}
.text-danger {
  color: #ef4444;
}
</style>
