import { createRouter, createWebHistory } from "vue-router";

import AuthLayout from "../layouts/AuthLayout.vue";
import CallbackView from "@/views/CallbackView.vue";
import ProfileView from "@/views/ProfileView.vue";
import { isAuthenticated } from "@/auth/token";
import AuthErrorView from "@/views/AuthErrorView.vue";

const router = createRouter({
  history: createWebHistory(),
  routes: [
    {
      path: "/",
      component: AuthLayout,
    },
    {
      path: "/callback",
      name: "callback",
      component: CallbackView,
    },
    {
      path: "/profile",
      name: "Profile",
      component: ProfileView,
      meta: { requiresAuth: true },
    },
    {
      path: "/authError",
      name: "AuthError",
      component: AuthErrorView,
    },
  ],
});

// authentication guard ( dont load profile page until token not generated)
// router.beforeEach((to, from, next) => {
//   if (to.meta.requiresAuth) {
//     if (!isAuthenticated()) {
//       return next("/");
//     }
//   }
//   next();
// });

router.beforeEach((to, from, next) => {
  // always allow auth error page
  if (to.path === "/authError") {
    return next();
  }

  if (to.meta.requiresAuth && !isAuthenticated()) {
    return next("/");
  }
  next();
});

export default router;
