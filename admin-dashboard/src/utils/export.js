/**
 * Export data to CSV format
 */
export function exportToCSV(data, filename, headers) {
  try {
    if (!data || data.length === 0) {
      throw new Error('No data to export')
    }

    // CSV headers
    const csvHeaders = headers.join(',')
    
    // CSV rows
    const csvRows = data.map(row => {
      return headers.map(header => {
        const value = getNestedValue(row, header)
        // Escape commas and quotes in values
        if (value === null || value === undefined) return ''
        const stringValue = String(value)
        // If value contains comma, quote, or newline, wrap in quotes and escape quotes
        if (stringValue.includes(',') || stringValue.includes('"') || stringValue.includes('\n')) {
          return `"${stringValue.replace(/"/g, '""')}"`
        }
        return stringValue
      }).join(',')
    })

    // Combine headers and rows
    const csvContent = [csvHeaders, ...csvRows].join('\n')

    // Create blob and download
    const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' })
    const url = window.URL.createObjectURL(blob)
    const link = document.createElement('a')
    link.href = url
    link.download = filename
    document.body.appendChild(link)
    link.click()
    document.body.removeChild(link)
    window.URL.revokeObjectURL(url)

    return true
  } catch (error) {
    console.error('Error exporting to CSV:', error)
    throw error
  }
}

/**
 * Get nested value from object using dot notation
 */
function getNestedValue(obj, path) {
  return path.split('.').reduce((current, prop) => {
    return current && current[prop] !== undefined ? current[prop] : null
  }, obj)
}

/**
 * Format date for CSV export
 */
export function formatDateForCSV(dateString) {
  if (!dateString) return ''
  try {
    const date = new Date(dateString)
    return date.toLocaleString()
  } catch {
    return dateString
  }
}

/**
 * Format currency for CSV export
 */
export function formatCurrencyForCSV(amount) {
  if (amount === null || amount === undefined) return '0.00'
  return parseFloat(amount).toFixed(2)
}

