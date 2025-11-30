import { createApp } from 'vue'
import { createPinia } from 'pinia'
import App from './App.vue'
import router from './router'

// Bootstrap CSS
import 'bootstrap/dist/css/bootstrap.min.css'

// Custom Theme CSS
import './assets/css/theme.css'

// Bootstrap JS
import 'bootstrap/dist/js/bootstrap.bundle.min.js'

// ApexCharts
import VueApexCharts from 'vue3-apexcharts'

const app = createApp(App)

app.use(VueApexCharts)

app.use(createPinia())
app.use(router)

app.mount('#app')

