<template>
  <AppLayout>
    <div class="px-4 py-6 sm:px-0">
      <div class="mb-8">
        <h1 class="text-2xl font-bold text-gray-900 mb-4">Portfolio</h1>
        
        <!-- Binance Connection -->
        <div v-if="!portfolioStore.binanceConnected" class="card mb-6">
          <h2 class="text-lg font-semibold text-gray-900 mb-4">Conectar Binance</h2>
          <p class="text-gray-600 mb-4">
            Conecte sua conta Binance (somente leitura) para visualizar seu portfolio.
          </p>
          
          <form @submit.prevent="connectBinance" class="space-y-4">
            <div>
              <label for="apiKey" class="block text-sm font-medium text-gray-700 mb-1">
                API Key
              </label>
              <input
                id="apiKey"
                v-model="apiKey"
                type="text"
                required
                class="input-field"
                placeholder="Sua API Key da Binance"
              />
            </div>
            
            <div>
              <label for="apiSecret" class="block text-sm font-medium text-gray-700 mb-1">
                API Secret
              </label>
              <input
                id="apiSecret"
                v-model="apiSecret"
                type="password"
                required
                class="input-field"
                placeholder="Seu API Secret da Binance"
              />
            </div>

            <div v-if="portfolioStore.error" class="text-red-600 text-sm">
              {{ portfolioStore.error }}
            </div>

            <button
              type="submit"
              :disabled="portfolioStore.loading"
              class="btn-primary"
            >
              <span v-if="portfolioStore.loading" class="mr-2">
                <svg class="animate-spin h-4 w-4" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
                  <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
                  <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
                </svg>
              </span>
              Conectar
            </button>
          </form>
        </div>

        <!-- Portfolio Data -->
        <div v-else>
          <div class="flex justify-between items-center mb-6">
            <h2 class="text-lg font-semibold text-gray-900">Suas Posições</h2>
            <button
              @click="refreshPortfolio"
              :disabled="portfolioStore.loading"
              class="btn-secondary"
            >
              <span v-if="portfolioStore.loading" class="mr-2">
                <svg class="animate-spin h-4 w-4" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
                  <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
                  <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
                </svg>
              </span>
              Atualizar
            </button>
          </div>

          <!-- Portfolio Summary -->
          <div v-if="portfolioStore.portfolio" class="grid grid-cols-1 md:grid-cols-3 gap-6 mb-8">
            <div class="card">
              <h3 class="text-sm font-medium text-gray-500 mb-1">Valor Total</h3>
              <p class="text-2xl font-bold text-gray-900">
                ${{ portfolioStore.portfolio.total_value_usd.toLocaleString('pt-BR', { minimumFractionDigits: 2 }) }}
              </p>
            </div>
            
            <div class="card">
              <h3 class="text-sm font-medium text-gray-500 mb-1">Posições</h3>
              <p class="text-2xl font-bold text-gray-900">
                {{ portfolioStore.portfolio.positions.length }}
              </p>
            </div>
            
            <div class="card">
              <h3 class="text-sm font-medium text-gray-500 mb-1">Última Atualização</h3>
              <p class="text-lg text-gray-900">
                {{ formatDate(portfolioStore.portfolio.last_updated) }}
              </p>
            </div>
          </div>

          <!-- Positions Table -->
          <div v-if="portfolioStore.portfolio?.positions.length" class="card">
            <div class="overflow-x-auto">
              <table class="min-w-full divide-y divide-gray-200">
                <thead class="bg-gray-50">
                  <tr>
                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                      Ativo
                    </th>
                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                      Quantidade
                    </th>
                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                      Valor (USD)
                    </th>
                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                      Alocação
                    </th>
                  </tr>
                </thead>
                <tbody class="bg-white divide-y divide-gray-200">
                  <tr v-for="position in portfolioStore.portfolio.positions" :key="position.symbol">
                    <td class="px-6 py-4 whitespace-nowrap text-sm font-medium text-gray-900">
                      {{ position.symbol }}
                    </td>
                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                      {{ position.quantity.toLocaleString('pt-BR', { maximumFractionDigits: 8 }) }}
                    </td>
                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                      ${{ position.value_usd.toLocaleString('pt-BR', { minimumFractionDigits: 2 }) }}
                    </td>
                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                      {{ (position.percentage * 100).toFixed(1) }}%
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>

          <div v-else-if="!portfolioStore.loading" class="card text-center py-8">
            <p class="text-gray-500">Nenhuma posição encontrada.</p>
          </div>
        </div>

        <div v-if="portfolioStore.error" class="mt-4 text-red-600 text-sm">
          {{ portfolioStore.error }}
        </div>
      </div>
    </div>
  </AppLayout>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import AppLayout from '@/components/AppLayout.vue'
import { usePortfolioStore } from '@/stores/portfolio'

const portfolioStore = usePortfolioStore()

const apiKey = ref('')
const apiSecret = ref('')

async function connectBinance() {
  const success = await portfolioStore.connectBinance({
    api_key: apiKey.value,
    api_secret: apiSecret.value
  })
  
  if (success) {
    apiKey.value = ''
    apiSecret.value = ''
    await refreshPortfolio()
  }
}

async function refreshPortfolio() {
  await portfolioStore.fetchPortfolio()
}

function formatDate(dateString: string) {
  return new Date(dateString).toLocaleString('pt-BR')
}

onMounted(() => {
  if (portfolioStore.binanceConnected) {
    refreshPortfolio()
  }
})
</script>
