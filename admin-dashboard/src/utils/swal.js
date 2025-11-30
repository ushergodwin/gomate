// SweetAlert2 is loaded via CDN in index.html
// We'll use the global Swal object
const Swal = window.Swal

/**
 * Show success alert
 */
export function showSuccess(title, text = '') {
  return Swal.fire({
    icon: 'success',
    title,
    text,
    confirmButtonText: 'OK',
    buttonsStyling: false,
    customClass: {
      confirmButton: 'btn btn-primary'
    }
  })
}

/**
 * Show error alert
 */
export function showError(title, text = '') {
  return Swal.fire({
    icon: 'error',
    title,
    text,
    confirmButtonText: 'OK',
    buttonsStyling: false,
    customClass: {
      confirmButton: 'btn btn-danger'
    }
  })
}

/**
 * Show confirmation dialog
 */
export function showConfirm(title, text = '', confirmText = 'Yes', cancelText = 'Cancel') {
  return Swal.fire({
    title,
    text,
    icon: 'warning',
    showCancelButton: true,
    confirmButtonText: confirmText,
    cancelButtonText: cancelText,
    buttonsStyling: false,
    customClass: {
      confirmButton: 'btn btn-primary ms-2',
      cancelButton: 'btn btn-secondary'
    },
    reverseButtons: true
  })
}

/**
 * Show delete confirmation
 */
export function showDeleteConfirm(itemName = 'this item') {
  return Swal.fire({
    title: 'Are you sure?',
    text: `You are about to delete ${itemName}. This action cannot be undone!`,
    icon: 'warning',
    showCancelButton: true,
    confirmButtonText: 'Yes, delete it!',
    cancelButtonText: 'Cancel',
    confirmButtonColor: '#dc3545',
    cancelButtonColor: '#6c757d',
    buttonsStyling: false,
    customClass: {
      confirmButton: 'btn btn-danger ms-2',
      cancelButton: 'btn btn-secondary'
    },
    reverseButtons: true
  })
}

/**
 * Show info alert
 */
export function showInfo(title, text = '') {
  return Swal.fire({
    icon: 'info',
    title,
    text,
    confirmButtonText: 'OK',
    buttonsStyling: false,
    customClass: {
      confirmButton: 'btn btn-primary'
    }
  })
}

/**
 * Show loading alert
 */
export function showLoading(title = 'Loading...') {
  return Swal.fire({
    title,
    allowOutsideClick: false,
    allowEscapeKey: false,
    didOpen: () => {
      Swal.showLoading()
    }
  })
}

/**
 * Close any open SweetAlert
 */
export function closeSwal() {
  Swal.close()
}

