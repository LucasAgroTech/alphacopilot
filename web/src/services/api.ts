import axios, { AxiosInstance, AxiosResponse } from 'axios'
import type {
  LoginCredentials,
  SignupCredentials,
  AuthTokens,
  BinanceCredentials,
  Portfolio,
  SimulationRequest,
  SimulationResult,
  ExplanationRequest,
  ExplanationResponse
} from '@/types'

class ApiService {
  private api: AxiosInstance
  private token: string | null = null

  constructor() {
    this.api = axios.create({
      baseURL: import.meta.env.VITE_API_BASE || 'http://localhost:8000',
      headers: {
        'Content-Type': 'application/json',
      },
    })

    // Interceptor para adicionar token automaticamente
    this.api.interceptors.request.use((config) => {
      if (this.token) {
        config.headers.Authorization = `Bearer ${this.token}`
      }
      return config
    })

    // Interceptor para lidar com erros de autenticação
    this.api.interceptors.response.use(
      (response) => response,
      (error) => {
        if (error.response?.status === 401) {
          this.clearToken()
          window.location.href = '/login'
        }
        return Promise.reject(error)
      }
    )
  }

  setToken(token: string) {
    this.token = token
    localStorage.setItem('auth_token', token)
  }

  getToken(): string | null {
    if (!this.token) {
      this.token = localStorage.getItem('auth_token')
    }
    return this.token
  }

  clearToken() {
    this.token = null
    localStorage.removeItem('auth_token')
  }

  // Auth endpoints
  async login(credentials: LoginCredentials): Promise<AuthTokens> {
    const response: AxiosResponse<AuthTokens> = await this.api.post('/auth/login', credentials)
    this.setToken(response.data.token)
    return response.data
  }

  async signup(credentials: SignupCredentials): Promise<AuthTokens> {
    const response: AxiosResponse<AuthTokens> = await this.api.post('/auth/signup', credentials)
    this.setToken(response.data.token)
    return response.data
  }

  async logout() {
    this.clearToken()
  }

  // Binance endpoints
  async connectBinance(credentials: BinanceCredentials): Promise<any> {
    const response = await this.api.post('/exchanges/binance/connect', credentials)
    return response.data
  }

  // Portfolio endpoints
  async getPortfolio(): Promise<Portfolio> {
    const response: AxiosResponse<Portfolio> = await this.api.get('/portfolio/positions')
    return response.data
  }

  // Strategy endpoints
  async simulateStrategy(request: SimulationRequest): Promise<SimulationResult> {
    const response: AxiosResponse<SimulationResult> = await this.api.post('/strategy/simulate', request)
    return response.data
  }

  async explainStrategy(request: ExplanationRequest): Promise<ExplanationResponse> {
    const response: AxiosResponse<ExplanationResponse> = await this.api.post('/strategy/explain', request)
    return response.data
  }
}

export const apiService = new ApiService()
