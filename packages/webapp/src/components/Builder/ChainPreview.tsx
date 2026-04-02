import type { ChainConfig } from '../../types/chain'

interface ChainPreviewProps {
  config: ChainConfig
}

export function ChainPreview({ config }: ChainPreviewProps) {
  return (
    <div className="w-72 border-l border-gray-800 bg-gray-900/50 overflow-y-auto">
      <div className="p-4">
        <h2 className="text-xs font-semibold text-gray-400 uppercase tracking-wider mb-4">
          Chain Configuration
        </h2>

        <div className="space-y-4 text-sm">
          <PreviewItem label="Name" value={config.chain_name || '—'} />
          <PreviewItem
            label="Consensus"
            value={config.consensus === 'poa' ? 'Proof of Authority' : 'Proof of Stake'}
          />
          <PreviewItem label="Block Time" value={`${config.block_time}s`} />
          <PreviewItem
            label="Gas Limit"
            value={config.gas_limit.toLocaleString()}
          />

          <div className="border-t border-gray-800 pt-4">
            <PreviewItem label="Token Name" value={config.gas_token_name || '—'} />
            <PreviewItem label="Symbol" value={config.gas_token_symbol || '—'} />
            <PreviewItem
              label="Supply"
              value={formatSupply(config.initial_supply)}
            />
          </div>

          <div className="border-t border-gray-800 pt-4">
            <PreviewItem
              label="Permissions"
              value={
                config.permissions === 'open'
                  ? 'Open (anyone)'
                  : config.permissions === 'allowlist'
                    ? 'Allowlist'
                    : 'KYC Required'
              }
            />
            <PreviewItem
              label="Governance"
              value={
                config.governance === 'single_admin'
                  ? 'Single Admin'
                  : config.governance === 'multisig'
                    ? 'Multisig'
                    : 'Token Vote'
              }
            />
          </div>

          <div className="border-t border-gray-800 pt-4">
            <PreviewItem
              label="Admin"
              value={
                config.admin_address
                  ? `${config.admin_address.slice(0, 8)}...${config.admin_address.slice(-6)}`
                  : 'Not set'
              }
              mono
            />
          </div>

          {/* JSON preview toggle */}
          <details className="border-t border-gray-800 pt-4">
            <summary className="text-xs text-gray-500 cursor-pointer hover:text-gray-300">
              View Raw JSON
            </summary>
            <pre className="mt-2 p-3 bg-gray-800 rounded-lg text-xs text-gray-400 overflow-x-auto max-h-64 overflow-y-auto">
              {JSON.stringify(config, null, 2)}
            </pre>
          </details>
        </div>
      </div>
    </div>
  )
}

function PreviewItem({
  label,
  value,
  mono,
}: {
  label: string
  value: string
  mono?: boolean
}) {
  return (
    <div className="flex justify-between items-center py-1">
      <span className="text-gray-500">{label}</span>
      <span className={`text-gray-200 ${mono ? 'font-mono text-xs' : ''}`}>{value}</span>
    </div>
  )
}

function formatSupply(supply: string): string {
  try {
    const num = BigInt(supply)
    const eth = num / BigInt(10 ** 18)
    if (eth >= 1_000_000n) return `${(Number(eth) / 1_000_000).toFixed(1)}M`
    if (eth >= 1_000n) return `${(Number(eth) / 1_000).toFixed(1)}K`
    return eth.toString()
  } catch {
    return supply
  }
}
