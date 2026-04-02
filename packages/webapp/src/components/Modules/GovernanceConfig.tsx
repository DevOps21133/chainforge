import type { ChainConfig } from '../../types/chain'

interface GovernanceConfigProps {
  config: ChainConfig
  onChange: (updates: Partial<ChainConfig>) => void
}

export function GovernanceConfig({ config, onChange }: GovernanceConfigProps) {
  const options = [
    {
      value: 'single_admin' as const,
      label: 'Single Admin',
      desc: 'One address controls all upgrades. Simple and fast.',
    },
    {
      value: 'multisig' as const,
      label: 'Multisig',
      desc: 'Multiple signers must approve upgrades (M-of-N).',
    },
    {
      value: 'token_vote' as const,
      label: 'Token Vote',
      desc: 'Token holders vote on upgrades. Most decentralized.',
      badge: 'Phase 2',
    },
  ]

  return (
    <div className="space-y-6">
      <div>
        <h3 className="text-lg font-semibold mb-1">Governance</h3>
        <p className="text-sm text-gray-500">Who can upgrade modules and change settings</p>
      </div>

      <div className="space-y-3">
        {options.map((opt) => (
          <button
            key={opt.value}
            onClick={() => onChange({ governance: opt.value })}
            className={`w-full p-4 rounded-lg border-2 text-left transition-all ${
              config.governance === opt.value
                ? 'border-forge-500 bg-forge-500/10'
                : 'border-gray-700 hover:border-gray-600'
            }`}
          >
            <div className="flex items-center justify-between">
              <div>
                <div className="font-medium">{opt.label}</div>
                <div className="text-sm text-gray-500">{opt.desc}</div>
              </div>
              {opt.badge && (
                <span className="text-[10px] bg-yellow-500/20 text-yellow-400 px-2 py-0.5 rounded-full">
                  {opt.badge}
                </span>
              )}
            </div>
          </button>
        ))}
      </div>
    </div>
  )
}
