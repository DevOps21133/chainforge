import type { ChainConfig } from '../../types/chain'

interface GasConfigProps {
  config: ChainConfig
  onChange: (updates: Partial<ChainConfig>) => void
}

export function GasConfig({ config, onChange }: GasConfigProps) {
  return (
    <div className="space-y-6">
      <div>
        <h3 className="text-lg font-semibold mb-1">Gas Token</h3>
        <p className="text-sm text-gray-500">Your chain's native token for paying gas fees</p>
      </div>

      {/* Token name */}
      <div className="space-y-2">
        <label className="text-sm font-medium text-gray-300">Token Name</label>
        <input
          type="text"
          value={config.gas_token_name}
          onChange={(e) => onChange({ gas_token_name: e.target.value })}
          placeholder="e.g., MyToken"
          className="w-full bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-sm focus:border-forge-500 focus:outline-none"
        />
      </div>

      {/* Token symbol */}
      <div className="space-y-2">
        <label className="text-sm font-medium text-gray-300">Token Symbol</label>
        <input
          type="text"
          value={config.gas_token_symbol}
          onChange={(e) => onChange({ gas_token_symbol: e.target.value.toUpperCase() })}
          placeholder="e.g., MYT"
          maxLength={10}
          className="w-full bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-sm font-mono focus:border-forge-500 focus:outline-none"
        />
      </div>

      {/* Initial supply */}
      <div className="space-y-2">
        <label className="text-sm font-medium text-gray-300">Initial Supply</label>
        <select
          value={config.initial_supply}
          onChange={(e) => onChange({ initial_supply: e.target.value })}
          className="w-full bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-sm focus:border-forge-500 focus:outline-none"
        >
          <option value="1000000000000000000000">1,000 tokens</option>
          <option value="1000000000000000000000000">1,000,000 tokens</option>
          <option value="1000000000000000000000000000">1,000,000,000 tokens</option>
          <option value="100000000000000000000000000000">100,000,000,000 tokens</option>
        </select>
        <p className="text-xs text-gray-600">
          Minted to the admin address at genesis
        </p>
      </div>

      {/* Preview */}
      <div className="p-4 bg-gray-800/50 rounded-lg border border-gray-700">
        <div className="text-xs text-gray-500 uppercase mb-2">Preview</div>
        <div className="flex items-center gap-3">
          <div className="w-10 h-10 rounded-full bg-forge-500/20 flex items-center justify-center text-forge-500 font-bold">
            {config.gas_token_symbol?.[0] || '?'}
          </div>
          <div>
            <div className="font-medium">{config.gas_token_name || 'Token'}</div>
            <div className="text-sm text-gray-500">{config.gas_token_symbol || 'TKN'}</div>
          </div>
        </div>
      </div>
    </div>
  )
}
