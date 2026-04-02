import type { ChainConfig } from '../types/chain'

export interface ValidationError {
  field: string
  message: string
}

/** Validate chain config before deploy */
export function validateConfig(config: ChainConfig): ValidationError[] {
  const errors: ValidationError[] = []

  if (!config.chain_name || config.chain_name.trim().length === 0) {
    errors.push({ field: 'chain_name', message: 'Chain name is required' })
  }
  if (config.chain_name.length > 100) {
    errors.push({ field: 'chain_name', message: 'Chain name must be under 100 characters' })
  }

  if (!config.admin_address) {
    errors.push({ field: 'admin_address', message: 'Admin wallet address is required' })
  } else if (!/^0x[a-fA-F0-9]{40}$/.test(config.admin_address)) {
    errors.push({ field: 'admin_address', message: 'Invalid Ethereum address' })
  }

  if (config.block_time < 1 || config.block_time > 60) {
    errors.push({ field: 'block_time', message: 'Block time must be 1-60 seconds' })
  }

  if (!config.gas_token_name) {
    errors.push({ field: 'gas_token_name', message: 'Token name is required' })
  }
  if (!config.gas_token_symbol) {
    errors.push({ field: 'gas_token_symbol', message: 'Token symbol is required' })
  }
  if (config.gas_token_symbol.length > 10) {
    errors.push({ field: 'gas_token_symbol', message: 'Symbol must be under 10 characters' })
  }

  return errors
}

/** Check if an address is a valid Ethereum address */
export function isValidAddress(address: string): boolean {
  return /^0x[a-fA-F0-9]{40}$/.test(address)
}
