import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { apiService } from '@/services/api'
import type { User, LoginCredentials, SignupCredentials } from '@/types'

export const useAuthStore = defineStore('auth', () => {
  const user = ref<User | null>(null)
  const loading = ref(false)
  const error = ref<string | null>(null)

  const isAuthenticated = computed(() => !!apiService.getToken())

  async function login(credentials: LoginCredentials) {
    loading.value = true
    error.value = null
    
    try {
      await apiService.login(credentials)
      // TODO: Buscar dados do usuário após login
      return true
    } catch (err: any) {
      error.value = err.response?.data?.detail || 'Erro ao fazer login'
      return false
    } finally {
      loading.value = false
    }
  }

  async function signup(credentials: SignupCredentials) {
    loading.value = true
    error.value = null
    
    try {
      await apiService.signup(credentials)
      // TODO: Buscar dados do usuário após signup
      return true
    } catch (err: any) {
      error.value = err.response?.data?.detail || 'Erro ao criar conta'
      return false
    } finally {
      loading.value = false
    }
  }

  function logout() {
    apiService.logout()
    user.value = null
  }

  function initializeAuth() {
    const token = apiService.getToken()
    if (token) {
      // TODO: Validar token e buscar dados do usuário
    }
  }

  return {
    user,
    loading,
    error,
    isAuthenticated,
    login,
    signup,
    logout,
    initializeAuth
  }
})
