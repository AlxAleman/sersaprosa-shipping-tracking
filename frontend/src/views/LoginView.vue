<script setup lang="ts">
import { ref } from 'vue';
import { useRouter } from 'vue-router';
import { api } from '../lib/api';
import { useAuthStore } from '../stores/auth';
import { useAsyncState } from '../composables/useAsyncState';

const email = ref('admin@sersaprosa.test');
const password = ref('');
const router = useRouter();
const authStore = useAuthStore();

const { status, errorMessage, execute } = useAsyncState(async () => {
  const { data } = await api.post<{ accessToken: string }>('/auth/login', {
    email: email.value,
    password: password.value,
  });
  authStore.setToken(data.accessToken);
  router.push('/');
  return data;
});

function onSubmit() {
  execute();
}
</script>

<template>
  <section class="login">
    <div class="login__card">
      <span class="login__eyebrow">Acceso</span>
      <h1>Iniciar sesión</h1>
      <p class="login__lead">Ingresa con tu cuenta para gestionar los envíos.</p>

      <form class="login__form" @submit.prevent="onSubmit">
        <label>
          <span>Email</span>
          <input v-model="email" type="email" required />
        </label>
        <label>
          <span>Contraseña</span>
          <input v-model="password" type="password" required />
        </label>
        <button type="submit" :disabled="status === 'loading'">
          {{ status === 'loading' ? 'Ingresando…' : 'Ingresar' }}
        </button>
        <p v-if="status === 'error'" class="login__error">{{ errorMessage }}</p>
      </form>
    </div>
  </section>
</template>

<style scoped>
.login {
  display: flex;
  justify-content: center;
  padding: 3.5rem 1.5rem;
}

.login__card {
  width: 100%;
  max-width: 22rem;
  padding: 2rem;
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: var(--radius-lg);
  box-shadow: var(--shadow-sm);
}

.login__eyebrow {
  display: inline-flex;
  align-items: center;
  padding: 0.3rem 0.75rem;
  border-radius: var(--radius-pill);
  background: var(--bg-muted);
  color: var(--text-muted);
  font-size: 0.7rem;
  font-weight: 600;
  letter-spacing: 0.02em;
  text-transform: uppercase;
  margin-bottom: 0.75rem;
}

.login__lead {
  color: var(--text-muted);
  font-size: 0.88rem;
  margin-bottom: 1.5rem;
}

.login__form {
  display: flex;
  flex-direction: column;
  gap: 1rem;
}

.login__form label {
  display: flex;
  flex-direction: column;
  gap: 0.4rem;
  font-size: 0.85rem;
  font-weight: 500;
  color: var(--text-muted);
}

.login__form input {
  padding: 0.6rem 0.75rem;
  border: 1px solid var(--border);
  border-radius: var(--radius-sm);
  background: var(--bg);
  color: var(--text);
  font-size: 0.95rem;
}

.login__form input:focus {
  outline: none;
  border-color: var(--gold-dark);
  box-shadow: 0 0 0 3px var(--gold-tint);
}

.login__form button {
  padding: 0.65rem 1rem;
  border: none;
  border-radius: var(--radius-sm);
  background: var(--gold);
  color: var(--text);
  font-weight: 600;
  cursor: pointer;
  transition: transform 0.2s ease, box-shadow 0.2s ease;
}

.login__form button:hover:not(:disabled) {
  transform: translateY(-1px);
  box-shadow: var(--shadow-md);
}

.login__form button:disabled {
  opacity: 0.6;
  cursor: not-allowed;
}

.login__error {
  color: var(--danger);
  font-size: 0.85rem;
  margin: 0;
}
</style>
