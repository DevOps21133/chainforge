/** Chain configuration — matches the JSON schema consumed by the chain engine */
export interface ChainConfig {
  chain_id?: number
  chain_name: string
  consensus: 'poa' | 'pos'
  block_time: number
  gas_limit: number
  gas_token: string
  gas_token_name: string
  gas_token_symbol: string
  initial_supply: string
  permissions: 'open' | 'allowlist' | 'kyc'
  governance: 'single_admin' | 'multisig' | 'token_vote'
  admin_address: string
  validators: string[]
  modules: ModuleConfig
  branding: BrandingConfig
}

export interface ModuleConfig {
  bridge: boolean
  explorer: boolean
  faucet: boolean
}

export interface BrandingConfig {
  primary_color: string
  logo_url: string
}

/** A module that can be placed on the builder canvas */
export interface BuilderModule {
  id: string
  name: string
  label: string
  description: string
  icon: string
  required: boolean
  enabled: boolean
  category: 'core' | 'optional' | 'infra'
}

/** Deploy progress step from SSE */
export interface DeployStep {
  step: string
  status: 'pending' | 'running' | 'completed' | 'failed'
  message: string
}

/** Chain response from the API */
export interface ChainResponse {
  id: number
  chain_id: number
  name: string
  status: string
  rpc_url: string | null
  ws_url: string | null
  explorer_url: string | null
  admin_address: string
  config: ChainConfig
  created_at: string
}

/** Chain status from monitoring */
export interface ChainStatus {
  chain_id: number
  status: string
  block_number: number | null
  peer_count: number | null
}
