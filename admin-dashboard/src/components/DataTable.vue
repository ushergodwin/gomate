<template>
  <div class="card shadow-sm">
    <div v-if="title || searchable" class="card-header bg-white border-bottom">
      <div class="d-flex justify-content-between align-items-center">
        <h5 v-if="title" class="mb-0">{{ title }}</h5>
        <div v-if="searchable" class="input-group" style="max-width: 300px;">
          <span class="input-group-text">
            <i class="fas fa-search"></i>
          </span>
          <input
            v-model="searchQuery"
            type="text"
            class="form-control"
            placeholder="Search..."
            @input="$emit('search', searchQuery)"
          />
        </div>
      </div>
    </div>
    <div class="card-body p-0">
      <div v-if="loading" class="text-center py-5">
        <div class="spinner-border text-primary" role="status">
          <span class="visually-hidden">Loading...</span>
        </div>
      </div>
      <div v-else-if="error" class="text-center py-5 text-danger">
        <i class="fas fa-exclamation-triangle"></i>
        <p class="mt-2">{{ error }}</p>
      </div>
      <div v-else class="table-responsive">
        <table class="table table-hover mb-0">
          <thead class="table-light">
            <tr>
              <th v-for="column in columns" :key="column.key" :style="column.style">
                {{ column.label }}
              </th>
              <th v-if="actions && actions.length > 0" style="width: 120px;">Actions</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="data.length === 0">
              <td :colspan="columns.length + (actions?.length > 0 ? 1 : 0)" class="text-center py-4 text-muted">
                No data available
              </td>
            </tr>
            <tr v-for="(row, index) in data" :key="index">
              <td v-for="column in columns" :key="column.key">
                <slot :name="`cell-${column.key}`" :row="row" :value="row[column.key]">
                  {{ formatCellValue(row[column.key], column) }}
                </slot>
              </td>
              <td v-if="actions && actions.length > 0">
                <div class="btn-group btn-group-sm" role="group">
                  <button
                    v-for="action in actions"
                    :key="action.key"
                    type="button"
                    class="btn"
                    :class="action.class || 'btn-outline-primary'"
                    :title="action.label"
                    @click="$emit('action', action.key, row)"
                  >
                    <i :class="action.icon"></i>
                  </button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
    <div v-if="pagination && !loading" class="card-footer bg-white border-top">
      <div class="d-flex justify-content-between align-items-center">
        <div class="text-muted">
          Showing {{ (currentPage - 1) * pageSize + 1 }} to
          {{ Math.min(currentPage * pageSize, total) }} of {{ total }} entries
        </div>
        <nav>
          <ul class="pagination pagination-sm mb-0">
            <li class="page-item" :class="{ disabled: currentPage === 1 }">
              <button class="page-link" @click="$emit('page-change', currentPage - 1)" :disabled="currentPage === 1">
                Previous
              </button>
            </li>
            <li
              v-for="page in visiblePages"
              :key="page"
              class="page-item"
              :class="{ active: page === currentPage }"
            >
              <button class="page-link" @click="$emit('page-change', page)">{{ page }}</button>
            </li>
            <li class="page-item" :class="{ disabled: currentPage === totalPages }">
              <button
                class="page-link"
                @click="$emit('page-change', currentPage + 1)"
                :disabled="currentPage === totalPages"
              >
                Next
              </button>
            </li>
          </ul>
        </nav>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed } from 'vue'
import { formatDate, formatCurrency, formatDateTime } from '../utils/formatters'

const props = defineProps({
  columns: {
    type: Array,
    required: true
  },
  data: {
    type: Array,
    default: () => []
  },
  loading: {
    type: Boolean,
    default: false
  },
  error: {
    type: String,
    default: null
  },
  title: {
    type: String,
    default: ''
  },
  searchable: {
    type: Boolean,
    default: false
  },
  pagination: {
    type: Boolean,
    default: false
  },
  currentPage: {
    type: Number,
    default: 1
  },
  pageSize: {
    type: Number,
    default: 10
  },
  total: {
    type: Number,
    default: 0
  },
  actions: {
    type: Array,
    default: () => []
  }
})

defineEmits(['search', 'page-change', 'action'])

const searchQuery = ref('')

const totalPages = computed(() => Math.ceil(props.total / props.pageSize))

const visiblePages = computed(() => {
  const pages = []
  const maxVisible = 5
  let start = Math.max(1, props.currentPage - Math.floor(maxVisible / 2))
  let end = Math.min(totalPages.value, start + maxVisible - 1)
  
  if (end - start < maxVisible - 1) {
    start = Math.max(1, end - maxVisible + 1)
  }
  
  for (let i = start; i <= end; i++) {
    pages.push(i)
  }
  
  return pages
})

function formatCellValue(value, column) {
  if (value === null || value === undefined) return 'N/A'
  
  if (column.format === 'currency') {
    return formatCurrency(value)
  }
  
  if (column.format === 'date') {
    return formatDate(value)
  }
  
  if (column.format === 'datetime') {
    return formatDateTime(value)
  }
  
  if (column.format === 'boolean') {
    return value ? 'Yes' : 'No'
  }
  
  if (typeof value === 'object') {
    return JSON.stringify(value)
  }
  
  return value
}
</script>

