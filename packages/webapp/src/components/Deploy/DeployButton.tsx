import { Rocket } from 'lucide-react'
import type { ChainConfig } from '../../types/chain'
import { validateConfig } from '../../lib/validators'

interface DeployButtonProps {
  config: ChainConfig
  onDeploy: () => void
  disabled?: boolean
}

export function DeployButton({ config, onDeploy, disabled }: DeployButtonProps) {
  const errors = validateConfig(config)
  const hasErrors = errors.length > 0

  return (
    <div className="border-t border-gray-800 bg-gray-900/80 backdrop-blur-sm p-4">
      <div className="max-w-7xl mx-auto flex items-center justify-between">
        <div>
          {hasErrors ? (
            <div className="text-sm text-red-400">
              {errors[0].message}
              {errors.length > 1 && ` (+${errors.length - 1} more)`}
            </div>
          ) : (
            <div className="text-sm text-gray-500">
              Ready to deploy <span className="text-white font-medium">{config.chain_name}</span>
            </div>
          )}
        </div>
        <button
          onClick={onDeploy}
          disabled={disabled || hasErrors}
          className="flex items-center gap-2 px-6 py-3 bg-forge-500 hover:bg-forge-400 disabled:bg-gray-700 disabled:text-gray-500 text-black font-bold rounded-xl transition-all shadow-lg shadow-forge-500/20 hover:shadow-forge-500/40 disabled:shadow-none"
        >
          <Rocket className="w-5 h-5" />
          Launch My Blockchain
        </button>
      </div>
    </div>
  )
}
