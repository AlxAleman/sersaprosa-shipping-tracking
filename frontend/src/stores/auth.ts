import { defineStore } from 'pinia';

const STORAGE_KEY = 'sersaprosa_token';

export const useAuthStore = defineStore('auth', {
  state: () => ({
    token: localStorage.getItem(STORAGE_KEY) as string | null,
  }),
  getters: {
    isAuthenticated: (state) => Boolean(state.token),
  },
  actions: {
    setToken(token: string) {
      this.token = token;
      localStorage.setItem(STORAGE_KEY, token);
    },
    clearToken() {
      this.token = null;
      localStorage.removeItem(STORAGE_KEY);
    },
  },
});
