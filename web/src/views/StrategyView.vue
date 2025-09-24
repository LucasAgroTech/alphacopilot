<template>
  <AppLayout>
    <div class="px-4 py-6 sm:px-0">
      <div class="mb-8">
        <h1 class="text-2xl font-bold text-gray-900 mb-4">Estratégias de Trading</h1>
        
        <!-- Strategy Configuration -->
        <div class="card mb-6">
          <h2 class="text-lg font-semibold text-gray-900 mb-4">Rebalanceamento por Bandas</h2>
          <p class="text-gray-600 mb-6">
            Configure a alocação desejada para cada ativo e a banda de tolerância para rebalanceamento.
          </p>
          
          <form @submit.prevent="runSimulation" class="space-y-6">
            <!-- Target Allocation -->
            <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
              <div>
                <label for="btcTarget" class="block text-sm font-medium text-gray-700 mb-1">
                  BTC Target (%)
                </label>
                <input
                  id="btcTarget"
                  v-model.number="btcTarget"
                  type="range"
                  min="0"
                  max="100"
                  class="w-full mb-2"
                  @input="updateUsdt"
                />
                <div class="text-center text-sm text-gray-600">{{ btcTarget }}%</div>
              </div>
              
              <div>
                <label for="ethTarget" class="block text-sm font-medium text-gray-700 mb-1">
                  ETH Target (%)
                </label>
                <input
                  id="ethTarget"
                  v-model.number="ethTarget"
                  type="range"
                  min="0"
                  max="100"
                  class="w-full mb-2"
                  @input="updateUsdt"
                />
                <div class="text-center text-sm text-gray-600">{{ ethTarget }}%</div>
              </div>
              
              <div>
                <label class="block text-sm font-medium text-gray-700 mb-1">
                  USDT (Calculado)
                </label>
                <div class="w-full h-6 bg-gray-200 rounded mb-2 flex items-center justify-center">
                  <span class="text-sm text-gray-600">{{ usdtTarget }}%</span>
                </div>
                <div class="text-center text-sm text-gray-600">{{ usdtTarget }}%</div>
              </div>
            </div>

            <!-- Band Configuration -->
            <div>
              <label for="band" class="block text-sm font-medium text-gray-700 mb-1">
                Banda de Tolerância (pontos percentuais)
              </label>
              <input
                id="band"
                v-model.number="band"
                type="range"
                min="1"
                max="20"
                class="w-full mb-2"
              />
              <div class="text-center text-sm text-gray-600">± {{ band }} p.p.</div>
            </div>

            <div v-if="strategyStore.error" class="text-red-600 text-sm">
              {{ strategyStore.error }}
            </div>

            <button
              type="submit"
              :disabled="strategyStore.loading"
              class="btn-primary w-full md:w-auto"
            >
              <span v-if="strategyStore.loading" class="mr-2">
                <svg class="animate-spin h-4 w-4" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
                  <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
                  <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
                </svg>
              </span>
              Simular Estratégia
            </button>
          </form>
        </div>

        <!-- Simulation Results -->
        <div v-if="strategyStore.simulation" class="card mb-6">
          <h2 class="text-lg font-semibold text-gray-900 mb-4">Resultados da Simulação</h2>
          
          <!-- KPIs -->
          <div class="grid grid-cols-1 md:grid-cols-3 gap-4 mb-6">
            <div class="bg-gray-50 p-4 rounded-lg">
              <h3 class="text-sm font-medium text-gray-500 mb-1">Valor Total</h3>
              <p class="text-xl font-bold text-gray-900">
                ${{ strategyStore.simulation.kpis.total_value.toLocaleString('pt-BR', { minimumFractionDigits: 2 }) }}
              </p>
            </div>
            
            <div class="bg-gray-50 p-4 rounded-lg">
              <h3 class="text-sm font-medium text-gray-500 mb-1">P&L (%)</h3>
              <p class="text-xl font-bold" :class="strategyStore.simulation.kpis.pnl_pct >= 0 ? 'text-green-600' : 'text-red-600'">
                {{ strategyStore.simulation.kpis.pnl_pct >= 0 ? '+' : '' }}{{ strategyStore.simulation.kpis.pnl_pct.toFixed(2) }}%
              </p>
            </div>
            
            <div class="bg-gray-50 p-4 rounded-lg">
              <h3 class="text-sm font-medium text-gray-500 mb-1">Ordens Sugeridas</h3>
              <p class="text-xl font-bold text-gray-900">
                {{ strategyStore.simulation.suggested_orders.length }}
              </p>
            </div>
          </div>

          <!-- Current vs Target Allocation -->
          <div class="mb-6">
            <h3 class="text-lg font-medium text-gray-900 mb-3">Alocação Atual vs Alvo</h3>
            <div class="space-y-3">
              <div v-for="(percentage, symbol) in strategyStore.simulation.kpis.alloc" :key="symbol" class="flex items-center">
                <div class="w-16 text-sm font-medium text-gray-700">{{ symbol }}</div>
                <div class="flex-1 mx-4">
                  <div class="w-full bg-gray-200 rounded-full h-6 relative">
                    <div 
                      class="bg-blue-500 h-6 rounded-full flex items-center justify-center text-white text-xs"
                      :style="{ width: `${percentage * 100}%` }"
                    >
                      {{ (percentage * 100).toFixed(1) }}%
                    </div>
                  </div>
                </div>
                <div class="w-16 text-sm text-gray-500 text-right">
                  Alvo: {{ getTargetAllocation(symbol) }}%
                </div>
              </div>
            </div>
          </div>

          <!-- Suggested Orders -->
          <div v-if="strategyStore.simulation.suggested_orders.length" class="mb-6">
            <h3 class="text-lg font-medium text-gray-900 mb-3">Ordens Sugeridas</h3>
            <div class="overflow-x-auto">
              <table class="min-w-full divide-y divide-gray-200">
                <thead class="bg-gray-50">
                  <tr>
                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                      Ativo
                    </th>
                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                      Tipo
                    </th>
                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                      Quantidade
                    </th>
                    <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                      Valor Estimado
                    </th>
                  </tr>
                </thead>
                <tbody class="bg-white divide-y divide-gray-200">
                  <tr v-for="order in strategyStore.simulation.suggested_orders" :key="`${order.symbol}-${order.side}`">
                    <td class="px-6 py-4 whitespace-nowrap text-sm font-medium text-gray-900">
                      {{ order.symbol }}
                    </td>
                    <td class="px-6 py-4 whitespace-nowrap text-sm">
                      <span 
                        class="px-2 py-1 text-xs font-semibold rounded-full"
                        :class="order.side === 'BUY' ? 'bg-green-100 text-green-800' : 'bg-red-100 text-red-800'"
                      >
                        {{ order.side }}
                      </span>
                    </td>
                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                      {{ order.quantity.toLocaleString('pt-BR', { maximumFractionDigits: 8 }) }}
                    </td>
                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                      ${{ order.estimated_value.toLocaleString('pt-BR', { minimumFractionDigits: 2 }) }}
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>

          <!-- Generate Explanation -->
          <div class="border-t pt-6">
            <button
              @click="generateExplanation"
              :disabled="strategyStore.loading"
              class="btn-secondary"
            >
              <span v-if="strategyStore.loading" class="mr-2">
                <svg class="animate-spin h-4 w-4" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
                  <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
                  <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
                </svg>
              </span>
              Gerar Explicação com IA
            </button>
          </div>
        </div>

        <!-- AI Explanation -->
        <div v-if="strategyStore.explanation" class="card">
          <h2 class="text-lg font-semibold text-gray-900 mb-4">Análise Inteligente</h2>
          <div class="prose prose-gray max-w-none" v-html="formatMarkdown(strategyStore.explanation)"></div>
        </div>
      </div>
    </div>
  </AppLayout>
</template>

<script setup lang="ts">
import { ref, computed } from 'vue'
import AppLayout from '@/components/AppLayout.vue'
import { useStrategyStore } from '@/stores/strategy'

const strategyStore = useStrategyStore()

const btcTarget = ref(55)
const ethTarget = ref(30)
const band = ref(5)

const usdtTarget = computed(() => 100 - btcTarget.value - ethTarget.value)

function updateUsdt() {
  // Ensure the total doesn't exceed 100%
  const total = btcTarget.value + ethTarget.value
  if (total > 100) {
    if (btcTarget.value > ethTarget.value) {
      btcTarget.value = 100 - ethTarget.value
    } else {
      ethTarget.value = 100 - btcTarget.value
    }
  }
}

async function runSimulation() {
  const request = {
    strategy: 'rebalance_bands',
    params: {
      target_allocation: {
        'BTC': btcTarget.value / 100,
        'ETH': ethTarget.value / 100,
        'USDT': usdtTarget.value / 100
      },
      band_pp: band.value
    }
  }
  
  await strategyStore.runSimulation(request)
}

async function generateExplanation() {
  if (!strategyStore.simulation) return
  
  const request = {
    profile: {
      risk: 'moderate',
      horizon_months: 12
    },
    kpis: strategyStore.simulation.kpis,
    current_allocation: strategyStore.simulation.kpis.alloc,
    target_allocation: {
      'BTC': btcTarget.value / 100,
      'ETH': ethTarget.value / 100,
      'USDT': usdtTarget.value / 100
    },
    strategy: 'rebalance_bands',
    suggested_orders: strategyStore.simulation.suggested_orders,
    notes: 'EMA10>EMA30 BTC/ETH; RSI neutro.'
  }
  
  await strategyStore.generateExplanation(request)
}

function getTargetAllocation(symbol: string): string {
  const targets = {
    'BTC': btcTarget.value,
    'ETH': ethTarget.value,
    'USDT': usdtTarget.value
  }
  return targets[symbol as keyof typeof targets]?.toString() || '0'
}

function formatMarkdown(text: string): string {
  // Simple markdown to HTML conversion
  return text
    .replace(/\*\*(.*?)\*\*/g, '<strong>$1</strong>')
    .replace(/\*(.*?)\*/g, '<em>$1</em>')
    .replace(/\n/g, '<br>')
}
</script>
