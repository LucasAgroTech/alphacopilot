import { defineStore } from 'pinia'
import { ref } from 'vue'
import { apiService } from '@/services/api'
import type { Portfolio, BinanceCredentials } from '@/types'

export const usePortfolioStore = defineStore('portfolio', () => {
  const portfolio = ref<Portfolio | null>(null)
  const loading = ref(false)
  const error = ref<string | null>(null)
  const binanceConnected = ref(false)

  async function connectBinance(credentials: BinanceCredentials) {
    loading.value = true
    error.value = null
    
    try {
      await apiService.connectBinance(credentials)
      binanceConnected.value = true
      return true
    } catch (err: any) {
      error.value = err.response?.data?.detail || 'Erro ao conectar com Binance'
      return false
    } finally {
      loading.value = false
    }
  }

  async function fetchPortfolio() {
    loading.value = true
    error.value = null
    
    try {
      portfolio.value = await apiService.getPortfolio()
      return true
    } catch (err: any) {
      error.value = err.response?.data?.detail || 'Erro ao buscar portfolio'
      return false
    } finally {
      loading.value = false
    }
  }

  function clearPortfolio() {
    portfolio.value = null
    binanceConnected.value = false
  }

  return {
    portfolio,
    loading,
    error,
    binanceConnected,
    connectBinance,
    fetchPortfolio,
    clearPortfolio
  }
})
