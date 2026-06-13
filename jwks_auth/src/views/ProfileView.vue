<script setup>
import { ref, onMounted } from "vue";
import api from "@/api/http";
import { clearToken, isAuthenticated } from "@/auth/token";
import { useRouter } from "vue-router";
// import router from "@/router";

let user = ref(null);
let error = ref(null);
let permissions = ref([]);
let isAdmin = ref(false);
let message = ref(null);
let loading = ref(true);
let is_active = ref(null);
let email = ref(null);
// let scopes = ref([]);

const router = useRouter();

onMounted(async () => {
  try {
    if (!isAuthenticated()) {
      error.value = {
        STATUS: 401,
        MESSAGE: "User is not authenticated",
        raw: null,
      };
      loading.value = false;
      return;
    }

    const apiRes = await api.get("/identity/profile");
    const data = apiRes?.data || {};
    user.value = data.USER || null;

    const userStatus = user.value[0].IS_ACTIVE;
    if (userStatus == 1) {
      is_active.value = "Active";
    } else {
      is_active.value = "Inactive";
    }

    email.value = user.value[0].EMAIL;
    permissions.value = data.PERMISSIONS || [];
    isAdmin.value = data.IS_ADMIN || false;
    message.value = data.MESSAGE || null;

    // scopes.value = data.JWT_SCOPES || [];
  } catch (err) {
    const response = err.response;
    error.value = {
      STATUS: response?.status || 500,
      MESSAGE: response?.data?.error || "Unknown server error",
      DETAIL: response?.data?.DETAIL || null,
      TYPE: response?.data?.TYPE || null,
    };

    // if (response?.status === 401) {
    //   setTimeout(() => {
    //     clearToken();
    //     window.location.href = "/";
    //   }, 2000);
    // }

    if (response?.status === 401) {
      clearToken();
      router.replace("/authError");
    }

    console.error("API error:", error.value);
  } finally {
    loading.value = false;
  }
});

// Logout api
const logout = async () => {
  try {
    const res = await api.post("/identity/logout"); // Ask backend for Auth0 logout URL
    const logoutUrl = res?.data?.LOGOUTURL;
    if (!logoutUrl) {
      throw new Error("Logout URL missing");
    }
    clearToken();
    window.location.href = logoutUrl; // Redirect to Auth0 logout
  } catch (err) {
    console.error("Logout failed", err);
    clearToken();
    window.location.href = "/authError";
  }
};
</script>

<template>
  <div class="profileOuter">
    <div class="container">
      <div class="row justify-content-center">
        <!-- Main column -->
        <div class="col-12 col-md-10 col-lg-8">
          <!-- Header -->
          <div class="text-center">
            <h1 class="fw-bold">Secure User Profile</h1>
            <p>Authenticated via OAuth 2.0 & JWKS (RS256)</p>
          </div>

          <!-- Loading -->
          <div v-if="loading" class="card loadingCard">
            <div class="spinner"></div>
            <p class="mt-3">Loading identity & permissions…</p>
          </div>

          <!-- Error -->
          <div v-else-if="error" class="card errorCard">
            <h3 class="mb-2" :class="error.STATUS === 403 ? 'text-warning' : 'text-danger'">
              {{ error.STATUS }} – {{ error.STATUS === 403 ? "Forbidden" : "Error" }}
            </h3>
            <p class="mb-0 text-light">{{ error.MESSAGE }}</p>
          </div>

          <!-- Profile Card -->
          <div v-else-if="user" class="card profileCard">
            <!-- User Identity -->
            <div class="section">
              <h3>User Identity</h3>
              <div class="infoRow text-light">
                <span class="label">Email</span>
                <span class="value email">{{ email }}</span>
              </div>
              <div class="infoRow">
                <span class="label text-light">Status</span>
                <span class="value" :class="is_active ? 'statusActive' : 'statusInactive'">
                  {{ is_active }}
                </span>
              </div>
            </div>

            <!-- Permissions -->
            <div class="section">
              <h3>Permissions</h3>
              <div class="badgeGroup">
                <span v-for="p in permissions" :key="p" class="badge permission"> {{ p }}</span>
              </div>
            </div>

            <!-- Access Level Notice -->
            <div class="section">
              <div v-if="isAdmin" class="alert alert-success">
                <strong>Administrator Access</strong><br />
                You have full system permissions.
              </div>
              <div v-else class="alert alert-warning">
                <strong>Standard User</strong><br />
                You have limited access. Administrative features are restricted.
              </div>
            </div>

            <!-- JWT Scopes 
            <div class="section">
              <h3>JWT Scopes</h3>
              <div class="badgeGroup">
                <span v-for="s in scopes" :key="s" class="badge scope">{{ s }}</span>
              </div>
            </div>-->

            <!-- Actions -->
            <div class="actions">
              <button class="logoutBtn bg-danger text-light" @click="logout">
                Logout Securely
              </button>
            </div>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.profileOuter {
  min-height: 100vh;
  background: #020617;
  padding: 2rem 0;
  color: #ffffff;
}
.card {
  background: #020617;
  border: 1px solid rgba(34, 197, 94, 0.25);
  border-radius: 16px;
  padding: 2rem;
  box-shadow: 0 10px 40px rgba(0, 0, 0, 0.6);
  animation: fadeUp 0.6s ease-out forwards;
}

/* Sections */
.section {
  margin-bottom: 2rem;
}

.section h3 {
  color: #22c55e;
  font-weight: 700;
  margin-bottom: 1rem;
}

/* Info rows */
.infoRow {
  display: flex;
  justify-content: space-between;
  gap: 1rem;
  padding: 0.75rem 0;
  border-bottom: 1px dashed rgba(34, 197, 94, 0.2);
}

.email {
  word-break: break-all;
}

/* Status */
.statusActive {
  color: #22c55e;
  font-weight: 700;
}

.statusInactive {
  color: #ef4444;
  font-weight: 700;
}

/* Badges */
.badgeGroup {
  display: flex;
  flex-wrap: wrap;
  gap: 0.5rem;
}

.badge {
  padding: 0.4rem 0.75rem;
  border-radius: 999px;
  font-size: 0.85rem;
  font-weight: 600;
}

.permission {
  background: rgba(34, 197, 94, 0.15);
  color: #22c55e;
  border: 1px solid rgba(34, 197, 94, 0.4);
}

.scope {
  background: rgba(59, 130, 246, 0.15);
  color: #60a5fa;
  border: 1px solid rgba(59, 130, 246, 0.4);
}

/* Actions */
.actions {
  text-align: right;
}

/* Button */
.logoutBtn {
  background: transparent;
  border: 1px solid #ef4444;
  color: #ef4444;
  padding: 0.6rem 1.4rem;
  border-radius: 8px;
  font-weight: 700;
  transition: all 0.2s ease;
}

.logoutBtn:hover {
  background: #ef4444;
  color: #ffffff;
}

/* Spinner */
.spinner {
  width: 60px;
  height: 60px;
  margin: 0 auto;
  border-radius: 50%;
  border: 5px solid rgba(34, 197, 94, 0.25);
  border-top-color: #22c55e;
  animation: spin 0.9s linear infinite;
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
    transform: translateY(12px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}
</style>
