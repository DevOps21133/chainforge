import type { ChainConfig } from '../../types/chain'

interface FaucetConfigProps {
  config: ChainConfig
}

export function FaucetConfig({ config }: FaucetConfigProps) {
  return (
    <div className="space-y-6">
      <div>
        <h3 className="text-lg font-semibold mb-1">Faucet</h3>
        <p className="text-sm text-gray-500">
          Dispenses {config.gas_token_symbol || 'tokens'} to users for testing
        </p>
      </div>

      <div className="space-y-3">
        <div className="flex items-center justify-between p-3 bg-gray-800/30 rounded-lg">
          <span className="text-sm text-gray-300">Drip Amount</span>
          <span className="text-sm text-gray-400">0.1 {config.gas_token_symbol}</span>
        </div>
        <div className="flex items-center justify-between p-3 bg-gray-800/30 rounded-lg">
          <span className="text-sm text-gray-300">Cooldown</span>
          <span className="text-sm text-gray-400">1 hour per address</span>
        </div>
        <div className="flex items-center justify-between p-3 bg-gray-800/30 rounded-lg">
          <span className="text-sm text-gray-300">Initial Funding</span>
          <span className="text-sm text-gray-400">10,000 {config.gas_token_symbol}</span>
        </div>
      </div>

      <p className="text-xs text-gray-600">
        Faucet settings can be modified after launch through the governance module.
        Pre-funded with 10,000 tokens at genesis.
      </p>
    </div>
  )
}
