<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue';
import { useRoute } from 'vue-router';
import { api } from '../lib/api';
import { useAsyncState } from '../composables/useAsyncState';
import PackageDetail from '../components/PackageDetail.vue';
import { ESTADO_LABEL } from '../constants/estado';
import type { Paquete } from '../types/package';

const route = useRoute();
const trackingNumber = ref('');

const {
  status: searchStatus,
  data: searched,
  errorMessage: searchError,
  execute: search,
} = useAsyncState(async (tn: string) => {
  const { data } = await api.get<Paquete>(`/packages/${tn}`);
  return data;
});

function onSubmit() {
  const tn = trackingNumber.value.trim();
  if (!tn) return;
  search(tn);
}

const {
  status: listStatus,
  data: paquetes,
  errorMessage: listError,
  execute: loadList,
} = useAsyncState(async () => {
  const { data } = await api.get<Paquete[]>('/packages');
  return data;
});

onMounted(() => {
  loadList();
  const tn = route.query.tn;
  if (typeof tn === 'string' && tn) {
    trackingNumber.value = tn;
    search(tn);
  }
});

const expandedId = ref<string | null>(null);
const detailCache = reactive<Record<string, Paquete>>({});
const detailLoadingFor = ref<string | null>(null);

async function toggleRow(paquete: Paquete) {
  if (expandedId.value === paquete.id) {
    expandedId.value = null;
    return;
  }
  expandedId.value = paquete.id;
  if (!detailCache[paquete.trackingNumber]) {
    detailLoadingFor.value = paquete.trackingNumber;
    const { data } = await api.get<Paquete>(`/packages/${paquete.trackingNumber}`);
    detailCache[paquete.trackingNumber] = data;
    detailLoadingFor.value = null;
  }
}

function formatFecha(iso?: string): string {
  return iso ? new Date(iso).toLocaleDateString() : '—';
}
</script>

<template>
  <section class="page">
    <div class="page__hero">
      <span class="page__eyebrow">Rastreo</span>
      <h1>Rastrea tu envío</h1>
      <p class="page__lead">Ingresa tu número de tracking para ver el estado en tiempo real.</p>

      <form class="search" @submit.prevent="onSubmit">
        <span class="search__icon">
          <svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
            <circle cx="11" cy="11" r="7" stroke="currentColor" stroke-width="1.6" />
            <path d="M20 20l-3.5-3.5" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" />
          </svg>
        </span>
        <input
          v-model="trackingNumber"
          type="text"
          placeholder="Ej. TRK-DEMO-0001"
          aria-label="Número de rastreo"
          required
        />
        <button type="submit" :disabled="searchStatus === 'loading'">
          {{ searchStatus === 'loading' ? 'Buscando…' : 'Rastrear' }}
        </button>
      </form>
    </div>

    <p v-if="searchStatus === 'error'" class="page__error">{{ searchError }}</p>
    <div v-else-if="searchStatus === 'success' && searched" class="card search-result">
      <PackageDetail :paquete="searched" />
    </div>

    <div class="page__subhead">
      <h2>Paquetes</h2>
      <span v-if="paquetes" class="page__count">{{ paquetes.length }}</span>
    </div>

    <p v-if="listStatus === 'loading'">Cargando…</p>
    <p v-else-if="listStatus === 'error'" class="page__error">{{ listError }}</p>

    <div v-else-if="paquetes" class="card table-card">
      <div class="table-wrap">
        <table class="table">
          <thead>
            <tr>
              <th></th>
              <th>Tracking</th>
              <th>Descripción</th>
              <th>Estado</th>
              <th>Creado</th>
            </tr>
          </thead>
          <tbody>
            <template v-for="paquete in paquetes" :key="paquete.id">
              <tr
                class="table__row"
                :class="{ 'table__row--open': expandedId === paquete.id }"
                @click="toggleRow(paquete)"
              >
                <td class="table__chevron">
                  <svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
                    <path d="M9 6l6 6-6 6" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" />
                  </svg>
                </td>
                <td class="table__tracking">{{ paquete.trackingNumber }}</td>
                <td>{{ paquete.descripcion }}</td>
                <td>
                  <span class="badge" :class="`badge--${paquete.estado.toLowerCase()}`">
                    {{ ESTADO_LABEL[paquete.estado] ?? paquete.estado }}
                  </span>
                </td>
                <td>{{ formatFecha(paquete.fechaCreacion) }}</td>
              </tr>
              <tr v-if="expandedId === paquete.id" class="table__expanded-row">
                <td colspan="5">
                  <p v-if="detailLoadingFor === paquete.trackingNumber" class="table__loading">Cargando detalle…</p>
                  <PackageDetail
                    v-else-if="detailCache[paquete.trackingNumber]"
                    :paquete="detailCache[paquete.trackingNumber]"
                  />
                </td>
              </tr>
            </template>
            <tr v-if="paquetes.length === 0">
              <td colspan="5">No hay paquetes registrados todavía.</td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </section>
</template>

<style scoped>
.page {
  max-width: 60rem;
  margin: 0 auto;
  padding: 2.5rem 1.5rem 4rem;
}

.page__hero {
  text-align: center;
  margin-bottom: 2.5rem;
}

.page__eyebrow {
  display: inline-flex;
  align-items: center;
  padding: 0.3rem 0.85rem;
  border-radius: var(--radius-pill);
  background: var(--bg-muted);
  color: var(--text-muted);
  font-size: 0.75rem;
  font-weight: 600;
  letter-spacing: 0.02em;
  text-transform: uppercase;
  margin-bottom: 1rem;
}

.page__hero h1 {
  margin: 0 0 0.5rem;
}

.page__lead {
  color: var(--text-muted);
  margin-bottom: 1.75rem;
}

.page__error {
  color: var(--danger);
}

.page__subhead {
  display: flex;
  align-items: center;
  gap: 0.6rem;
  margin: 3rem 0 1rem;
}

.page__subhead h2 {
  margin: 0;
}

.page__count {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  min-width: 1.5rem;
  height: 1.5rem;
  padding: 0 0.4rem;
  border-radius: var(--radius-pill);
  background: var(--bg-muted);
  color: var(--text-muted);
  font-size: 0.75rem;
  font-weight: 700;
}

.card {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: var(--radius-lg);
  box-shadow: var(--shadow-sm);
}

.search {
  display: flex;
  align-items: center;
  gap: 0.5rem;
  max-width: 32rem;
  margin: 0 auto;
  padding: 0.4rem 0.4rem 0.4rem 1rem;
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: var(--radius-pill);
  box-shadow: var(--shadow-sm);
}

.search__icon {
  display: flex;
  color: var(--text-muted);
}

.search__icon svg {
  width: 1.1rem;
  height: 1.1rem;
}

.search input {
  flex: 1;
  min-width: 0;
  padding: 0.55rem 0;
  border: none;
  outline: none;
  background: transparent;
  color: var(--text);
  font-size: 0.95rem;
}

.search button {
  flex-shrink: 0;
  padding: 0.6rem 1.35rem;
  border: none;
  border-radius: var(--radius-pill);
  background: var(--gold);
  color: var(--text);
  font-weight: 600;
  cursor: pointer;
  transition: transform 0.2s ease, box-shadow 0.2s ease;
}

.search button:hover:not(:disabled) {
  transform: translateY(-1px);
  box-shadow: var(--shadow-md);
}

.search button:disabled {
  opacity: 0.6;
  cursor: not-allowed;
}

.search-result {
  max-width: 40rem;
  margin: 0 auto 1.5rem;
}

.table-wrap {
  overflow-x: auto;
}

.table {
  width: 100%;
  border-collapse: collapse;
  font-size: 0.88rem;
}

.table th,
.table td {
  text-align: left;
  padding: 0.75rem 0.9rem;
  border-bottom: 1px solid var(--border);
}

.table thead th {
  white-space: nowrap;
  color: var(--text-muted);
  font-weight: 600;
  font-size: 0.75rem;
  text-transform: uppercase;
  letter-spacing: 0.02em;
}

.table tbody tr:last-child td {
  border-bottom: none;
}

.table__tracking {
  font-weight: 600;
}

.table__chevron {
  width: 1.5rem;
  padding-right: 0;
}

.table__chevron svg {
  width: 0.9rem;
  height: 0.9rem;
  color: var(--text-muted);
  transition: transform 0.2s ease;
}

.table__row--open .table__chevron svg {
  transform: rotate(90deg);
}

.table__row {
  cursor: pointer;
  transition: background 0.15s ease;
}

.table__row:hover {
  background: var(--bg-muted);
}

.table__row--open {
  background: var(--bg-muted);
}

.table__expanded-row td {
  background: var(--bg-muted);
  padding: 0;
}

.table__loading {
  padding: 1.5rem;
  color: var(--text-muted);
}

.badge {
  display: inline-flex;
  align-items: center;
  padding: 0.2rem 0.65rem;
  border-radius: var(--radius-pill);
  font-size: 0.75rem;
  font-weight: 600;
  background: var(--bg-muted);
  color: var(--text-muted);
  white-space: nowrap;
}

.badge--registrado,
.badge--en_sucursal {
  background: var(--gold-tint);
  color: var(--gold-dark);
}

.badge--en_transito {
  background: var(--info-bg);
  color: var(--info);
}

.badge--entregado {
  background: var(--success-bg);
  color: var(--success);
}

.badge--cancelado {
  background: var(--danger-bg);
  color: var(--danger);
}

@media (max-width: 480px) {
  .search {
    flex-wrap: wrap;
    border-radius: var(--radius-lg);
  }

  .search button {
    width: 100%;
  }
}
</style>
