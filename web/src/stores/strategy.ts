import { defineStore } from 'pinia'
import { ref } from 'vue'
import { apiService } from '@/services/api'
import type { SimulationRequest, SimulationResult, ExplanationRequest } from '@/types'

export const useStrategyStore = defineStore('strategy', () => {
  const simulation = ref<SimulationResult | null>(null)
  const explanation = ref<string | null>(null)
  const loading = ref(false)
  const error = ref<string | null>(null)

  async function runSimulation(request: SimulationRequest) {
    loading.value = true
    error.value = null
    
    try {
      simulation.value = await apiService.simulateStrategy(request)
      return true
    } catch (err: any) {
      error.value = err.response?.data?.detail || 'Erro ao executar simulação'
      return false
    } finally {
      loading.value = false
    }
  }

  async function generateExplanation(request: ExplanationRequest) {
    loading.value = true
    error.value = null
    
    try {
      const response = await apiService.explainStrategy(request)
      explanation.value = response.explanation_md
      return true
    } catch (err: any) {
      error.value = err.response?.data?.detail || 'Erro ao gerar explicação'
      return false
    } finally {
      loading.value = false
    }
  }

  function clearResults() {
    simulation.value = null
    explanation.value = null
  }

  return {
    simulation,
    explanation,
    loading,
    error,
    runSimulation,
    generateExplanation,
    clearResults
  }
})
