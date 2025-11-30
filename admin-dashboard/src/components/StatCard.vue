<template>
  <div class="card shadow-sm">
    <div class="card-body">
      <div class="d-flex justify-content-between align-items-start">
        <div>
          <h6 class="text-muted text-uppercase mb-2" style="font-size: 0.75rem;">
            {{ title }}
          </h6>
          <h3 class="mb-0">{{ formattedValue }}</h3>
          <small v-if="subtitle" class="text-muted">{{ subtitle }}</small>
        </div>
        <div class="icon-wrapper" :class="`bg-${color}-light`">
          <i :class="icon" :style="{ color: iconColor || iconColorComputed }"></i>
        </div>
      </div>
      <div v-if="trend" class="mt-3">
        <small :class="trend > 0 ? 'text-success' : 'text-danger'">
          <i :class="trend > 0 ? 'fas fa-arrow-up' : 'fas fa-arrow-down'"></i>
          {{ Math.abs(trend) }}% {{ trend > 0 ? 'increase' : 'decrease' }}
        </small>
      </div>
    </div>
  </div>
</template>

<script setup>
import { computed } from 'vue'
import { formatCurrency } from '../utils/formatters'

const props = defineProps({
  title: {
    type: String,
    required: true
  },
  value: {
    type: [Number, String],
    required: true
  },
  subtitle: {
    type: String,
    default: ''
  },
  icon: {
    type: String,
    default: 'fas fa-chart-line'
  },
  color: {
    type: String,
    default: 'primary'
  },
  iconColor: {
    type: String,
    default: null
  },
  formatAsCurrency: {
    type: Boolean,
    default: false
  },
  trend: {
    type: Number,
    default: null
  }
})

const formattedValue = computed(() => {
  if (props.formatAsCurrency) {
    return formatCurrency(props.value)
  }
  return props.value.toLocaleString()
})

const iconColorComputed = computed(() => {
  if (props.color === 'primary') {
    return '#F7941D'
  }
  if (props.color === 'warning') {
    return '#FFB700'
  }
  return props.iconColor || getComputedStyle(document.documentElement).getPropertyValue(`--bs-${props.color}`) || '#F7941D'
})
</script>

<style scoped>
.icon-wrapper {
  width: 48px;
  height: 48px;
  border-radius: 8px;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 1.5rem;
}

.bg-primary-light {
  background-color: rgba(247, 148, 29, 0.1);
}

.bg-success-light {
  background-color: rgba(25, 135, 84, 0.1);
}

.bg-warning-light {
  background-color: rgba(255, 183, 0, 0.1);
}

.bg-danger-light {
  background-color: rgba(220, 53, 69, 0.1);
}

.bg-info-light {
  background-color: rgba(13, 202, 240, 0.1);
}
</style>

