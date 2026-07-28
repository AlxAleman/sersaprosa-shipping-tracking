<script setup lang="ts">
import ShipmentStepper from './ShipmentStepper.vue';
import TrackingHistory from './TrackingHistory.vue';
import { ESTADO_LABEL } from '../constants/estado';
import type { Paquete } from '../types/package';

defineProps<{ paquete: Paquete }>();
</script>

<template>
  <div class="detail">
    <div class="detail__summary">
      <div>
        <p class="detail__tracking">{{ paquete.trackingNumber }}</p>
        <span class="detail__estado" :class="`detail__estado--${paquete.estado.toLowerCase()}`">
          <span class="detail__estado-dot" />
          {{ ESTADO_LABEL[paquete.estado] ?? paquete.estado }}
        </span>
        <p class="detail__desc">{{ paquete.descripcion }} · {{ paquete.pesoKg }} kg</p>
      </div>
      <p v-if="paquete.fechaEntrega" class="detail__entrega">
        Entregado el {{ new Date(paquete.fechaEntrega).toLocaleString() }}
      </p>
    </div>

    <ShipmentStepper :estado="paquete.estado" />

    <details class="detail__history" open>
      <summary>Historial de rastreo</summary>
      <TrackingHistory :historial="paquete.historial" />
    </details>
  </div>
</template>

<style scoped>
.detail {
  padding: 1.5rem;
}

.detail__summary {
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  align-items: flex-start;
  gap: 0.5rem;
  margin-bottom: 1.5rem;
}

.detail__tracking {
  margin: 0 0 0.375rem;
  font-size: 1.05rem;
  font-weight: 700;
  letter-spacing: -0.01em;
}

.detail__estado {
  display: inline-flex;
  align-items: center;
  gap: 0.375rem;
  padding: 0.2rem 0.65rem;
  border-radius: var(--radius-pill);
  background: var(--bg-muted);
  color: var(--text-muted);
  font-size: 0.75rem;
  font-weight: 600;
}

.detail__estado-dot {
  width: 0.4rem;
  height: 0.4rem;
  border-radius: 50%;
  background: currentColor;
}

.detail__estado--entregado {
  background: var(--success-bg);
  color: var(--success);
}

.detail__estado--cancelado {
  background: var(--danger-bg);
  color: var(--danger);
}

.detail__estado--en_transito {
  background: var(--info-bg);
  color: var(--info);
}

.detail__estado--registrado,
.detail__estado--en_sucursal {
  background: var(--gold-tint);
  color: var(--gold-dark);
}

.detail__desc {
  margin: 0.5rem 0 0;
  color: var(--text-muted);
  font-size: 0.85rem;
}

.detail__entrega {
  margin: 0;
  font-size: 0.8rem;
  color: var(--text-muted);
}

.detail__history {
  margin-top: 1.75rem;
}

.detail__history summary {
  cursor: pointer;
  font-weight: 600;
  font-size: 0.9rem;
  padding: 0.5rem 0;
}
</style>
