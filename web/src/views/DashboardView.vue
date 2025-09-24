<template>
  <AppLayout>
    <div class="px-4 py-6 sm:px-0">
      <div class="border-4 border-dashed border-gray-200 rounded-lg p-8">
        <div class="text-center">
          <h1 class="text-3xl font-bold text-gray-900 mb-4">
            Bem-vindo ao AlphaCopilot
          </h1>
          <p class="text-lg text-gray-600 mb-8">
            Sua plataforma de inteligência para trading de criptomoedas
          </p>
          
          <div class="grid grid-cols-1 md:grid-cols-3 gap-6 max-w-4xl mx-auto">
            <div class="card text-center">
              <div class="w-12 h-12 mx-auto mb-4 text-primary-600">
                <svg fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 19v-6a2 2 0 00-2-2H5a2 2 0 00-2 2v6a2 2 0 002 2h2a2 2 0 002-2zm0 0V9a2 2 0 012-2h2a2 2 0 012 2v10m-6 0a2 2 0 002 2h2a2 2 0 002-2m0 0V5a2 2 0 012-2h2a2 2 0 012 2v14a2 2 0 01-2 2h-2a2 2 0 01-2-2z" />
                </svg>
              </div>
              <h3 class="text-lg font-semibold text-gray-900 mb-2">Portfolio</h3>
              <p class="text-gray-600 mb-4">Visualize suas posições e performance</p>
              <router-link to="/portfolio" class="btn-primary">
                Ver Portfolio
              </router-link>
            </div>

            <div class="card text-center">
              <div class="w-12 h-12 mx-auto mb-4 text-primary-600">
                <svg fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M13 7h8m0 0v8m0-8l-8 8-4-4-6 6" />
                </svg>
              </div>
              <h3 class="text-lg font-semibold text-gray-900 mb-2">Estratégias</h3>
              <p class="text-gray-600 mb-4">Simule e otimize suas estratégias</p>
              <router-link to="/strategy" class="btn-primary">
                Ver Estratégias
              </router-link>
            </div>

            <div class="card text-center">
              <div class="w-12 h-12 mx-auto mb-4 text-primary-600">
                <svg fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9.663 17h4.673M12 3v1m6.364 1.636l-.707.707M21 12h-1M4 12H3m3.343-5.657l-.707-.707m2.828 9.9a5 5 0 117.072 0l-.548.547A3.374 3.374 0 0014 18.469V19a2 2 0 11-4 0v-.531c0-.895-.356-1.754-.988-2.386l-.548-.547z" />
                </svg>
              </div>
              <h3 class="text-lg font-semibold text-gray-900 mb-2">IA Trading</h3>
              <p class="text-gray-600 mb-4">Análises inteligentes e insights</p>
              <button class="btn-secondary" disabled>
                Em breve
              </button>
            </div>
          </div>
        </div>
      </div>
    </div>
  </AppLayout>
</template>

<script setup lang="ts">
import AppLayout from '@/components/AppLayout.vue'
</script>
