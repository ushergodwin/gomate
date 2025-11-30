<template>
  <div class="card shadow-sm">
    <div class="card-header bg-white border-bottom">
      <div class="d-flex justify-content-between align-items-center">
        <h5 class="mb-0">{{ title }}</h5>
        <div v-if="showFilters" class="btn-group btn-group-sm" role="group">
          <button
            v-for="filter in filters"
            :key="filter.value"
            type="button"
            class="btn"
            :class="selectedFilter === filter.value ? 'btn-primary' : 'btn-outline-primary'"
            @click="$emit('filter-change', filter.value)"
          >
            {{ filter.label }}
          </button>
        </div>
      </div>
    </div>
    <div class="card-body">
      <div v-if="loading" class="text-center py-5">
        <div class="spinner-border text-primary" role="status">
          <span class="visually-hidden">Loading...</span>
        </div>
      </div>
      <div v-else-if="error" class="text-center py-5 text-danger">
        <i class="fas fa-exclamation-triangle"></i>
        <p class="mt-2">{{ error }}</p>
      </div>
      <div v-else ref="chartContainer" style="position: relative; height: 300px;">
        <slot></slot>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref } from 'vue'

defineProps({
  title: {
    type: String,
    required: true
  },
  loading: {
    type: Boolean,
    default: false
  },
  error: {
    type: String,
    default: null
  },
  showFilters: {
    type: Boolean,
    default: false
  },
  filters: {
    type: Array,
    default: () => []
  },
  selectedFilter: {
    type: String,
    default: ''
  }
})

defineEmits(['filter-change'])

const chartContainer = ref(null)
</script>

