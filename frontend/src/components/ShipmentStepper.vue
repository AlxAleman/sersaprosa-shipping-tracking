<script setup lang="ts">
import { computed } from 'vue';
import type { EstadoPaquete } from '../types/package';

const props = defineProps<{ estado: EstadoPaquete }>();

const STEPS: Array<{ key: EstadoPaquete; label: string }> = [
  { key: 'REGISTRADO', label: 'Registrado' },
  { key: 'EN_SUCURSAL', label: 'En sucursal' },
  { key: 'EN_TRANSITO', label: 'En tránsito' },
  { key: 'ENTREGADO', label: 'Entregado' },
];

const currentIndex = computed(() => STEPS.findIndex((step) => step.key === props.estado));
</script>

<template>
  <div v-if="estado === 'CANCELADO'" class="stepper-cancelled">
    <svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
      <circle cx="12" cy="12" r="9" stroke="currentColor" stroke-width="1.6" />
      <path d="M9 9l6 6M15 9l-6 6" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" />
    </svg>
    <span>Envío cancelado</span>
  </div>

  <ol v-else class="stepper">
    <li
      v-for="(step, index) in STEPS"
      :key="step.key"
      class="stepper__step"
      :class="{
        'stepper__step--filled': index <= currentIndex,
        'stepper__step--current': index === currentIndex,
      }"
    >
      <span v-if="index > 0" class="stepper__line" :class="{ 'stepper__line--filled': index <= currentIndex }" />

      <span class="stepper__icon-box">
        <span class="stepper__badge">{{ String(index + 1).padStart(2, '0') }}</span>

        <svg v-if="step.key === 'REGISTRADO'" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
          <rect x="6" y="4" width="12" height="16" rx="2" stroke="currentColor" stroke-width="1.5" />
          <path d="M9 3.5h6v2H9z" stroke="currentColor" stroke-width="1.5" stroke-linejoin="round" />
          <path d="M9 12h6M9 15h4" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" />
        </svg>

        <svg v-else-if="step.key === 'EN_SUCURSAL'" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
          <path d="M4 9.5 12 4l8 5.5" stroke="currentColor" stroke-width="1.5" stroke-linejoin="round" />
          <path d="M5 9.5V20h14V9.5" stroke="currentColor" stroke-width="1.5" stroke-linejoin="round" />
          <path d="M10 20v-5h4v5" stroke="currentColor" stroke-width="1.5" stroke-linejoin="round" />
        </svg>

        <svg v-else-if="step.key === 'EN_TRANSITO'" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
          <path d="M3 16V7a1 1 0 0 1 1-1h9v10" stroke="currentColor" stroke-width="1.5" stroke-linejoin="round" />
          <path d="M13 10h4l3 3v3h-7z" stroke="currentColor" stroke-width="1.5" stroke-linejoin="round" />
          <circle cx="7.5" cy="17" r="1.6" stroke="currentColor" stroke-width="1.5" />
          <circle cx="17" cy="17" r="1.6" stroke="currentColor" stroke-width="1.5" />
        </svg>

        <svg v-else viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
          <path
            d="M12 21s7-6.1 7-11.5A7 7 0 0 0 5 9.5C5 14.9 12 21 12 21Z"
            stroke="currentColor"
            stroke-width="1.5"
            stroke-linejoin="round"
          />
          <circle cx="12" cy="9.5" r="2.25" stroke="currentColor" stroke-width="1.5" />
        </svg>
      </span>

      <span class="stepper__label">{{ step.label }}</span>
    </li>
  </ol>
</template>

<style scoped>
.stepper {
  display: flex;
  justify-content: space-between;
  margin: 0;
  padding: 0.5rem 0 0;
  list-style: none;
}

.stepper__step {
  position: relative;
  flex: 1;
  display: flex;
  flex-direction: column;
  align-items: center;
  text-align: center;
  gap: 0.65rem;
}

.stepper__line {
  position: absolute;
  top: 1.6rem;
  left: -50%;
  width: 100%;
  height: 3px;
  background: var(--border);
  z-index: 0;
}

.stepper__line--filled {
  background: var(--gold);
}

.stepper__icon-box {
  position: relative;
  z-index: 1;
  display: flex;
  align-items: center;
  justify-content: center;
  width: 3.25rem;
  height: 3.25rem;
  border-radius: var(--radius-md);
  background: var(--surface);
  border: 1px solid var(--border);
  color: var(--text-muted);
  transition: border-color 0.25s ease, color 0.25s ease, box-shadow 0.25s ease;
}

.stepper__icon-box svg {
  width: 1.5rem;
  height: 1.5rem;
}

.stepper__step--filled .stepper__icon-box {
  border-color: var(--gold-dark);
  color: var(--text);
  box-shadow: var(--shadow-sm);
}

.stepper__step--current .stepper__icon-box {
  box-shadow: 0 0 0 3px var(--gold-tint), var(--shadow-md);
}

.stepper__badge {
  position: absolute;
  top: -0.55rem;
  right: -0.55rem;
  width: 1.35rem;
  height: 1.35rem;
  display: flex;
  align-items: center;
  justify-content: center;
  border-radius: 6px;
  background: var(--border);
  color: var(--text-muted);
  font-size: 0.62rem;
  font-weight: 700;
}

.stepper__step--filled .stepper__badge {
  background: var(--gold);
  color: var(--text);
}

.stepper__label {
  font-size: 0.8rem;
  color: var(--text-muted);
}

.stepper__step--current .stepper__label {
  color: var(--text);
  font-weight: 700;
}

.stepper-cancelled {
  display: flex;
  align-items: center;
  gap: 0.5rem;
  padding: 1rem 0;
  color: var(--danger);
  font-weight: 600;
}

.stepper-cancelled svg {
  width: 1.35rem;
  height: 1.35rem;
}

@media (max-width: 480px) {
  .stepper__icon-box {
    width: 2.5rem;
    height: 2.5rem;
  }

  .stepper__icon-box svg {
    width: 1.15rem;
    height: 1.15rem;
  }

  .stepper__line {
    top: 1.25rem;
  }

  .stepper__label {
    font-size: 0.68rem;
  }
}
</style>
