<template>
  <div class="min-h-screen flex items-center justify-center bg-gray-50 py-12 px-4 sm:px-6 lg:px-8">
    <div class="max-w-md w-full space-y-8">
      <div>
        <h2 class="mt-6 text-center text-3xl font-extrabold text-gray-900">
          AlphaCopilot
        </h2>
        <p class="mt-2 text-center text-sm text-gray-600">
          {{ isSignup ? 'Criar nova conta' : 'Entrar em sua conta' }}
        </p>
      </div>
      
      <form class="mt-8 space-y-6" @submit.prevent="handleSubmit">
        <div>
          <label for="email" class="sr-only">Email</label>
          <input
            id="email"
            v-model="email"
            name="email"
            type="email"
            autocomplete="email"
            required
            class="input-field"
            placeholder="Endereço de email"
          />
        </div>
        
        <div>
          <label for="password" class="sr-only">Senha</label>
          <input
            id="password"
            v-model="password"
            name="password"
            type="password"
            autocomplete="current-password"
            required
            class="input-field"
            placeholder="Senha"
          />
        </div>

        <div v-if="authStore.error" class="text-red-600 text-sm text-center">
          {{ authStore.error }}
        </div>

        <div>
          <button
            type="submit"
            :disabled="authStore.loading"
            class="group relative w-full flex justify-center py-2 px-4 border border-transparent text-sm font-medium rounded-md text-white bg-primary-600 hover:bg-primary-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-primary-500 disabled:opacity-50"
          >
            <span v-if="authStore.loading" class="mr-2">
              <svg class="animate-spin h-4 w-4" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
                <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
                <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
              </svg>
            </span>
            {{ isSignup ? 'Criar conta' : 'Entrar' }}
          </button>
        </div>

        <div class="text-center">
          <button
            type="button"
            @click="isSignup = !isSignup"
            class="text-primary-600 hover:text-primary-500 text-sm"
          >
            {{ isSignup ? 'Já tem conta? Entrar' : 'Não tem conta? Criar conta' }}
          </button>
        </div>
      </form>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'

const router = useRouter()
const authStore = useAuthStore()

const email = ref('')
const password = ref('')
const isSignup = ref(false)

async function handleSubmit() {
  const credentials = {
    email: email.value,
    password: password.value
  }

  let success = false
  
  if (isSignup.value) {
    success = await authStore.signup(credentials)
  } else {
    success = await authStore.login(credentials)
  }

  if (success) {
    router.push('/dashboard')
  }
}
</script>
