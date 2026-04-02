import { Check, Loader2, X } from 'lucide-react'
import type { DeployStep } from '../../types/chain'

interface DeployProgressProps {
  steps: DeployStep[]
  chainName: string
}

const STEP_LABELS: Record<string, string> = {
  generate_config: 'Generating chain configuration',
  create_genesis: 'Creating genesis block',
  prepare_docker: 'Preparing infrastructure',
  start_node: 'Starting your node',
  wait_block: 'Waiting for first block',
  launch_explorer: 'Launching block explorer',
  complete: 'Your blockchain is LIVE!',
}

export function DeployProgress({ steps, chainName }: DeployProgressProps) {
  return (
    <div className="min-h-screen flex items-center justify-center p-8">
      <div className="max-w-lg w-full">
        <div className="text-center mb-8">
          <h2 className="text-2xl font-bold mb-2">Deploying {chainName}</h2>
          <p className="text-gray-500">This usually takes about 30 seconds</p>
        </div>

        <div className="space-y-4">
          {steps.map((step) => (
            <div
              key={step.step}
              className={`flex items-center gap-4 p-4 rounded-xl border transition-all ${
                step.status === 'completed'
                  ? 'border-forge-500/30 bg-forge-500/5'
                  : step.status === 'running'
                    ? 'border-forge-500 bg-forge-500/10 shadow-lg shadow-forge-500/10'
                    : step.status === 'failed'
                      ? 'border-red-500/30 bg-red-500/5'
                      : 'border-gray-800 bg-gray-800/30'
              }`}
            >
              <StepIcon status={step.status} />
              <div className="flex-1">
                <div className="text-sm font-medium">
                  {STEP_LABELS[step.step] || step.step}
                </div>
                {step.status === 'failed' && (
                  <div className="text-xs text-red-400 mt-1">{step.message}</div>
                )}
              </div>
            </div>
          ))}
        </div>

        {/* Progress bar */}
        <div className="mt-6">
          <div className="h-1 bg-gray-800 rounded-full overflow-hidden">
            <div
              className="h-full bg-forge-500 transition-all duration-500 rounded-full"
              style={{
                width: `${(steps.filter((s) => s.status === 'completed').length / 7) * 100}%`,
              }}
            />
          </div>
        </div>
      </div>
    </div>
  )
}

function StepIcon({ status }: { status: string }) {
  switch (status) {
    case 'completed':
      return (
        <div className="w-8 h-8 rounded-full bg-forge-500 flex items-center justify-center">
          <Check className="w-4 h-4 text-black" />
        </div>
      )
    case 'running':
      return (
        <div className="w-8 h-8 rounded-full bg-forge-500/20 flex items-center justify-center">
          <Loader2 className="w-4 h-4 text-forge-500 animate-spin" />
        </div>
      )
    case 'failed':
      return (
        <div className="w-8 h-8 rounded-full bg-red-500/20 flex items-center justify-center">
          <X className="w-4 h-4 text-red-500" />
        </div>
      )
    default:
      return <div className="w-8 h-8 rounded-full bg-gray-800 border border-gray-700" />
  }
}
