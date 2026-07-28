<script setup lang="ts">
import { computed } from 'vue';
import type { EstadoEnvio } from '../types/package';
import { ESTADO_LABEL } from '../constants/estado';

const props = defineProps<{ historial: EstadoEnvio[] }>();

const ordenado = computed(() =>
  [...props.historial].sort(
    (a, b) => new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime(),
  ),
);

function formatFecha(iso: string): string {
  return new Date(iso).toLocaleString(undefined, {
    weekday: 'short',
    year: 'numeric',
    month: 'short',
    day: 'numeric',
    hour: 'numeric',
    minute: '2-digit',
  });
}
</script>

<template>
  <ul class="history">
    <li v-for="(item, index) in ordenado" :key="item.id" class="history__row" :class="{ 'history__row--latest': index === 0 }">
      <span class="history__dot" />
      <span class="history__date">{{ formatFecha(item.createdAt) }}</span>
      <span class="history__status">
        {{ ESTADO_LABEL[item.estado] ?? item.estado }}
        <template v-if="item.ubicacion"> · {{ item.ubicacion }}</template>
      </span>
      <span v-if="item.comentario" class="history__comentario">{{ item.comentario }}</span>
    </li>
  </ul>
</template>

<style scoped>
.history {
  list-style: none;
  margin: 0;
  padding: 0;
  border-top: 1px solid var(--border);
}

.history__row {
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  gap: 0.15rem 0.75rem;
  padding: 0.7rem 0;
  border-bottom: 1px solid var(--border);
  font-size: 0.85rem;
}

.history__dot {
  width: 0.4rem;
  height: 0.4rem;
  border-radius: 50%;
  background: var(--border);
  align-self: center;
}

.history__row--latest .history__dot {
  background: var(--gold-dark);
}

.history__date {
  min-width: 11rem;
  color: var(--text-muted);
}

.history__status {
  font-weight: 500;
}

.history__row--latest .history__status {
  font-weight: 700;
}

.history__comentario {
  flex-basis: 100%;
  padding-left: 1.15rem;
  color: var(--text-muted);
  font-size: 0.8rem;
}
</style>
