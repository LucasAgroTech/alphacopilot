export interface User {
  id: string
  email: string
  created_at: string
}

export interface AuthTokens {
  token: string
  refresh_token?: string
}

export interface LoginCredentials {
  email: string
  password: string
}

export interface SignupCredentials {
  email: string
  password: string
}

export interface BinanceCredentials {
  api_key: string
  api_secret: string
}

export interface Position {
  symbol: string
  quantity: number
  value_usd: number
  percentage: number
}

export interface Portfolio {
  total_value_usd: number
  positions: Position[]
  last_updated: string
}

export interface StrategyParams {
  target_allocation: Record<string, number>
  band_pp: number
}

export interface SimulationRequest {
  strategy: string
  params: StrategyParams
}

export interface SimulationResult {
  kpis: {
    alloc: Record<string, number>
    total_value: number
    pnl_pct: number
  }
  suggested_orders: Array<{
    symbol: string
    side: 'BUY' | 'SELL'
    quantity: number
    estimated_value: number
  }>
}

export interface ExplanationRequest {
  profile: {
    risk: string
    horizon_months: number
  }
  kpis: any
  current_allocation: Record<string, number>
  target_allocation: Record<string, number>
  strategy: string
  suggested_orders: any[]
  notes: string
}

export interface ExplanationResponse {
  explanation_md: string
}
