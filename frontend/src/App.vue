<script setup lang="ts">
import { RouterLink, RouterView, useRouter } from 'vue-router';
import { useAuthStore } from './stores/auth';

const authStore = useAuthStore();
const router = useRouter();

function logout() {
  authStore.clearToken();
  router.push('/login');
}
</script>

<template>
  <header class="app-header">
    <RouterLink to="/" class="app-header__brand">
      <span class="app-header__name">Sersaprosa</span>
    </RouterLink>

    <nav>
      <RouterLink v-if="!authStore.isAuthenticated" to="/login" class="app-header__cta">
        Iniciar sesión
      </RouterLink>
      <button v-else type="button" class="app-header__logout" @click="logout">
        Cerrar sesión
      </button>
    </nav>
  </header>
  <main class="app-main">
    <RouterView />
  </main>
</template>

<style scoped>
.app-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 1rem 1.75rem;
  border-bottom: 1px solid var(--border);
  background: var(--bg);
}

.app-header__brand {
  display: flex;
  align-items: center;
  gap: 0.5rem;
  text-decoration: none;
  color: var(--text);
}

.app-header__name {
  font-weight: 700;
  font-size: 1.05rem;
  letter-spacing: -0.01em;
}

.app-header nav {
  display: flex;
  align-items: center;
  gap: 1rem;
}

.app-header__cta {
  display: inline-flex;
  align-items: center;
  padding: 0.5rem 1.1rem;
  border-radius: var(--radius-pill);
  background: var(--gold);
  color: var(--text);
  font-weight: 600;
  font-size: 0.9rem;
  text-decoration: none;
  transition: transform 0.2s ease, box-shadow 0.2s ease;
}

.app-header__cta:hover {
  transform: translateY(-1px);
  box-shadow: var(--shadow-md);
}

.app-header__logout {
  background: none;
  border: none;
  cursor: pointer;
  color: var(--text-muted);
  font: inherit;
  font-weight: 500;
  font-size: 0.9rem;
  transition: color 0.2s ease;
}

.app-header__logout:hover {
  color: var(--text);
}

.app-main {
  flex: 1;
  width: 100%;
}
</style>
