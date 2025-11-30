<template>
  <div class="d-flex justify-content-center align-items-center" :style="{ minHeight: height }">
    <div class="spinner-border" :class="spinnerClass" role="status">
      <span class="visually-hidden">Loading...</span>
    </div>
  </div>
</template>

<script setup>
import { computed } from 'vue'

const props = defineProps({
  size: {
    type: String,
    default: 'md', // sm, md, lg
    validator: (value) => ['sm', 'md', 'lg'].includes(value)
  },
  height: {
    type: String,
    default: '200px'
  }
})

const spinnerClass = computed(() => {
  const sizeMap = {
    sm: 'spinner-border-sm',
    md: '',
    lg: 'spinner-border-lg'
  }
  return sizeMap[props.size] || ''
})
</script>

