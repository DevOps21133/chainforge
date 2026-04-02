import type { ChainConfig } from '../../types/chain'

interface BridgeConfigProps {
  config: ChainConfig
  onChange: (updates: Partial<ChainConfig>) => void
}

export function BridgeConfig({ config, onChange }: BridgeConfigProps) {
  return (
    <div className="space-y-6">
      <div>
        <h3 className="text-lg font-semibold mb-1">Bridge</h3>
        <p className="text-sm text-gray-500">Cross-chain asset transfers between your chain and Ethereum</p>
      </div>

      <div className="p-4 bg-gray-800/50 rounded-lg border border-gray-700">
        <div className="flex items-center gap-3 mb-3">
          <div className="w-10 h-10 rounded-lg bg-blue-500/20 flex items-center justify-center">
            <span className="text-blue-400 font-bold">E</span>
          </div>
          <div className="text-gray-400">→</div>
          <div className="w-10 h-10 rounded-lg bg-forge-500/20 flex items-center justify-center">
            <span className="text-forge-400 font-bold">{config.gas_token_symbol?.[0] || '?'}</span>
          </div>
        </div>
        <p className="text-sm text-gray-400">
          Lock-and-mint bridge. Users deposit ETH on Ethereum, receive wrapped tokens on your chain.
        </p>
      </div>

      <div className="space-y-3">
        <div className="flex items-center justify-between p-3 bg-gray-800/30 rounded-lg">
          <span className="text-sm text-gray-300">Bridge Fee</span>
          <span className="text-sm text-gray-400">0.1% (configurable post-launch)</span>
        </div>
        <div className="flex items-center justify-between p-3 bg-gray-800/30 rounded-lg">
          <span className="text-sm text-gray-300">Daily Limit</span>
          <span className="text-sm text-gray-400">100 ETH per address</span>
        </div>
        <div className="flex items-center justify-between p-3 bg-gray-800/30 rounded-lg">
          <span className="text-sm text-gray-300">Relayer</span>
          <span className="text-sm text-gray-400">Admin address</span>
        </div>
      </div>

      <p className="text-xs text-gray-600">
        Bridge settings can be modified after launch through the governance module.
      </p>
    </div>
  )
}
