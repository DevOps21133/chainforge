import type { ChainConfig, ChainResponse, ChainStatus, DeployStep } from '../types/chain'

const API_BASE = '/api'

/** Create a new chain */
export async function createChain(config: ChainConfig): Promise<ChainResponse> {
  const res = await fetch(`${API_BASE}/chains`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      chain_name: config.chain_name,
      consensus: config.consensus,
      block_time: config.block_time,
      gas_limit: config.gas_limit,
      gas_token_name: config.gas_token_name,
      gas_token_symbol: config.gas_token_symbol,
      initial_supply: config.initial_supply,
      permissions: config.permissions,
      governance: config.governance,
      admin_address: config.admin_address,
      validators: config.validators.length > 0 ? config.validators : [config.admin_address],
      modules: config.modules,
      branding: config.branding,
    }),
  })
  if (!res.ok) {
    const err = await res.json().catch(() => ({ detail: res.statusText }))
    throw new Error(err.detail || 'Failed to create chain')
  }
  return res.json()
}

/** List all chains */
export async function listChains(): Promise<ChainResponse[]> {
  const res = await fetch(`${API_BASE}/chains`)
  if (!res.ok) throw new Error('Failed to list chains')
  return res.json()
}

/** Get a chain by ID */
export async function getChain(chainId: number): Promise<ChainResponse> {
  const res = await fetch(`${API_BASE}/chains/${chainId}`)
  if (!res.ok) throw new Error('Chain not found')
  return res.json()
}

/** Deploy a chain — returns an EventSource for SSE progress */
export function deployChain(
  chainId: number,
  onStep: (step: DeployStep) => void,
  onError: (error: string) => void,
  onComplete: () => void,
): () => void {
  const eventSource = new EventSource(`${API_BASE}/chains/${chainId}/deploy`)

  eventSource.addEventListener('deploy_step', (event) => {
    const step: DeployStep = JSON.parse(event.data)
    onStep(step)
    if (step.step === 'complete' && step.status === 'completed') {
      eventSource.close()
      onComplete()
    }
    if (step.status === 'failed') {
      eventSource.close()
      onError(step.message)
    }
  })

  eventSource.addEventListener('error', (event) => {
    const data = (event as any).data
    if (data) {
      const parsed = JSON.parse(data)
      onError(parsed.error)
    } else {
      onError('Connection lost')
    }
    eventSource.close()
  })

  eventSource.onerror = () => {
    eventSource.close()
  }

  // Return cleanup function
  return () => eventSource.close()
}

/** Get chain status */
export async function getChainStatus(chainId: number): Promise<ChainStatus> {
  const res = await fetch(`${API_BASE}/chains/${chainId}/status`)
  if (!res.ok) throw new Error('Failed to get status')
  return res.json()
}

/** Stop a chain */
export async function stopChain(chainId: number): Promise<void> {
  const res = await fetch(`${API_BASE}/chains/${chainId}/stop`, { method: 'POST' })
  if (!res.ok) throw new Error('Failed to stop chain')
}
