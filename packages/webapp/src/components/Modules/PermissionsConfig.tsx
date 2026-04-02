import type { ChainConfig } from '../../types/chain'

interface PermissionsConfigProps {
  config: ChainConfig
  onChange: (updates: Partial<ChainConfig>) => void
}

export function PermissionsConfig({ config, onChange }: PermissionsConfigProps) {
  const options = [
    {
      value: 'open' as const,
      label: 'Open',
      desc: 'Anyone can use your chain. No restrictions.',
      icon: '🌐',
    },
    {
      value: 'allowlist' as const,
      label: 'Allowlist',
      desc: 'Only whitelisted addresses can transact.',
      icon: '📋',
    },
    {
      value: 'kyc' as const,
      label: 'KYC Required',
      desc: 'Users need KYC verification from an approved provider.',
      icon: '🛂',
    },
  ]

  return (
    <div className="space-y-6">
      <div>
        <h3 className="text-lg font-semibold mb-1">Permissions</h3>
        <p className="text-sm text-gray-500">Who can use your blockchain</p>
      </div>

      <div className="space-y-3">
        {options.map((opt) => (
          <button
            key={opt.value}
            onClick={() => onChange({ permissions: opt.value })}
            className={`w-full p-4 rounded-lg border-2 text-left transition-all ${
              config.permissions === opt.value
                ? 'border-forge-500 bg-forge-500/10'
                : 'border-gray-700 hover:border-gray-600'
            }`}
          >
            <div className="flex items-center gap-3">
              <span className="text-2xl">{opt.icon}</span>
              <div>
                <div className="font-medium">{opt.label}</div>
                <div className="text-sm text-gray-500">{opt.desc}</div>
              </div>
            </div>
          </button>
        ))}
      </div>
    </div>
  )
}
