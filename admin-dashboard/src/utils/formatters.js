/**
 * Format currency amount
 */
export function formatCurrency(amount, currency = 'UGX') {
  return new Intl.NumberFormat('en-US', {
    style: 'currency',
    currency: currency,
    minimumFractionDigits: 0,
    maximumFractionDigits: 2
  }).format(amount)
}

/**
 * Format date to readable string
 */
export function formatDate(dateString, options = {}) {
  if (!dateString) return 'N/A'
  
  const date = new Date(dateString)
  const defaultOptions = {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
    ...options
  }
  
  return new Intl.DateTimeFormat('en-US', defaultOptions).format(date)
}

/**
 * Format date and time
 */
export function formatDateTime(dateString) {
  if (!dateString) return 'N/A'
  
  const date = new Date(dateString)
  return new Intl.DateTimeFormat('en-US', {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
    hour: '2-digit',
    minute: '2-digit'
  }).format(date)
}

/**
 * Format relative time (e.g., "2 hours ago")
 */
export function formatRelativeTime(dateString) {
  if (!dateString) return 'N/A'
  
  const date = new Date(dateString)
  const now = new Date()
  const diffInSeconds = Math.floor((now - date) / 1000)
  
  if (diffInSeconds < 60) return 'Just now'
  if (diffInSeconds < 3600) return `${Math.floor(diffInSeconds / 60)} minutes ago`
  if (diffInSeconds < 86400) return `${Math.floor(diffInSeconds / 3600)} hours ago`
  if (diffInSeconds < 604800) return `${Math.floor(diffInSeconds / 86400)} days ago`
  
  return formatDate(dateString)
}

/**
 * Format phone number
 */
export function formatPhoneNumber(phone) {
  if (!phone) return 'N/A'
  // Remove any non-digit characters
  const cleaned = phone.replace(/\D/g, '')
  // Format as +256 XXX XXX XXX
  if (cleaned.length >= 9) {
    return `+256 ${cleaned.slice(-9).match(/.{1,3}/g).join(' ')}`
  }
  return phone
}

/**
 * Format trip status with badge color
 */
export function formatTripStatus(status) {
  const statusMap = {
    completed: { label: 'Completed', class: 'success' },
    cancelled: { label: 'Cancelled', class: 'danger' },
    upcoming: { label: 'Upcoming', class: 'info' },
    in_progress: { label: 'In Progress', class: 'warning' }
  }
  
  return statusMap[status] || { label: status, class: 'secondary' }
}

/**
 * Format payment status with badge color
 */
export function formatPaymentStatus(status) {
  const statusMap = {
    success: { label: 'Success', class: 'success' },
    completed: { label: 'Successful', class: 'success' }, // Treat "completed" as "successful"
    failed: { label: 'Failed', class: 'danger' },
    pending: { label: 'Pending', class: 'warning' }
  }
  
  return statusMap[status] || { label: status, class: 'secondary' }
}

/**
 * Format rating (e.g., 4.5 stars)
 */
export function formatRating(rating) {
  if (!rating && rating !== 0) return 'N/A'
  return `${Number(rating).toFixed(1)} ⭐`
}

/**
 * Truncate text with ellipsis
 */
export function truncateText(text, maxLength = 50) {
  if (!text) return ''
  if (text.length <= maxLength) return text
  return text.substring(0, maxLength) + '...'
}

/**
 * Get initials from name
 */
export function getInitials(firstName, lastName) {
  const first = firstName?.charAt(0).toUpperCase() || ''
  const last = lastName?.charAt(0).toUpperCase() || ''
  return first + last
}

