import type { ChainConfig } from '../../types/chain'

interface ConsensusConfigProps {
  config: ChainConfig
  onChange: (updates: Partial<ChainConfig>) => void
}

export function ConsensusConfig({ config, onChange }: ConsensusConfigProps) {
  return (
    <div className="space-y-6">
      <div>
        <h3 className="text-lg font-semibold mb-1">Consensus Mechanism</h3>
        <p className="text-sm text-gray-500">How blocks are produced on your chain</p>
      </div>

      {/* Consensus type */}
      <div className="space-y-3">
        <label className="text-sm font-medium text-gray-300">Type</label>
        <div className="grid grid-cols-2 gap-3">
          <button
            onClick={() => onChange({ consensus: 'poa' })}
            className={`p-4 rounded-lg border-2 text-left transition-all ${
              config.consensus === 'poa'
                ? 'border-forge-500 bg-forge-500/10'
                : 'border-gray-700 hover:border-gray-600'
            }`}
          >
            <div className="font-medium">Proof of Authority</div>
            <div className="text-xs text-gray-500 mt-1">
              Fast, low cost. Validators are trusted parties.
            </div>
          </button>
          <button
            onClick={() => onChange({ consensus: 'pos' })}
            className={`p-4 rounded-lg border-2 text-left transition-all ${
              config.consensus === 'pos'
                ? 'border-forge-500 bg-forge-500/10'
                : 'border-gray-700 hover:border-gray-600'
            }`}
          >
            <div className="font-medium">Proof of Stake</div>
            <div className="text-xs text-gray-500 mt-1">
              Decentralized. Validators stake tokens.
            </div>
            <div className="text-[10px] text-yellow-500 mt-1">Coming in Phase 2</div>
          </button>
        </div>
      </div>

      {/* Block time slider */}
      <div className="space-y-2">
        <div className="flex justify-between items-center">
          <label className="text-sm font-medium text-gray-300">Block Time</label>
          <span className="text-sm text-forge-500 font-mono">{config.block_time}s</span>
        </div>
        <input
          type="range"
          min={1}
          max={15}
          value={config.block_time}
          onChange={(e) => onChange({ block_time: Number(e.target.value) })}
          className="w-full accent-forge-500"
        />
        <div className="flex justify-between text-xs text-gray-600">
          <span>1s (fast)</span>
          <span>15s (slow)</span>
        </div>
      </div>

      {/* Gas limit */}
      <div className="space-y-2">
        <label className="text-sm font-medium text-gray-300">Gas Limit per Block</label>
        <select
          value={config.gas_limit}
          onChange={(e) => onChange({ gas_limit: Number(e.target.value) })}
          className="w-full bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-sm focus:border-forge-500 focus:outline-none"
        >
          <option value={8000000}>8M (conservative)</option>
          <option value={15000000}>15M (moderate)</option>
          <option value={30000000}>30M (standard)</option>
          <option value={60000000}>60M (high throughput)</option>
          <option value={100000000}>100M (maximum)</option>
        </select>
      </div>
    </div>
  )
}
