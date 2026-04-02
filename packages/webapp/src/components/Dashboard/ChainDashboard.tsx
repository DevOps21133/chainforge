import { Activity, Box, Users, Fuel } from 'lucide-react'
import { useChainStatus } from '../../hooks/useChainStatus'
import type { ChainConfig } from '../../types/chain'

interface ChainDashboardProps {
  chainId: number
  config: ChainConfig
  rpcUrl: string | null
  explorerUrl: string | null
}

export function ChainDashboard({ chainId, config, rpcUrl, explorerUrl }: ChainDashboardProps) {
  const { status } = useChainStatus(chainId)

  return (
    <div className="max-w-5xl mx-auto p-8">
      {/* Header */}
      <div className="flex items-center justify-between mb-8">
        <div>
          <h1 className="text-2xl font-bold">{config.chain_name}</h1>
          <p className="text-gray-500">Chain ID: {chainId}</p>
        </div>
        <div className="flex items-center gap-2">
          <div
            className={`w-2.5 h-2.5 rounded-full ${
              status?.status === 'healthy' ? 'bg-forge-500 animate-pulse' : 'bg-yellow-500'
            }`}
          />
          <span className="text-sm text-gray-400">
            {status?.status === 'healthy' ? 'Running' : status?.status || 'Checking...'}
          </span>
        </div>
      </div>

      {/* Stats grid */}
      <div className="grid grid-cols-4 gap-4 mb-8">
        <StatCard
          icon={<Box className="w-5 h-5" />}
          label="Block Height"
          value={status?.block_number?.toLocaleString() || '—'}
        />
        <StatCard
          icon={<Users className="w-5 h-5" />}
          label="Peers"
          value={String(status?.peer_count ?? '—')}
        />
        <StatCard
          icon={<Activity className="w-5 h-5" />}
          label="Consensus"
          value={config.consensus === 'poa' ? 'PoA' : 'PoS'}
        />
        <StatCard
          icon={<Fuel className="w-5 h-5" />}
          label="Token"
          value={config.gas_token_symbol}
        />
      </div>

      {/* Endpoints */}
      <div className="bg-gray-900 rounded-xl border border-gray-800 p-6 mb-6">
        <h2 className="text-lg font-semibold mb-4">Endpoints</h2>
        <div className="space-y-3">
          {rpcUrl && (
            <div className="flex items-center gap-3">
              <span className="text-sm text-gray-500 w-24">RPC</span>
              <code className="text-sm text-gray-300 bg-gray-800 px-3 py-1 rounded font-mono">
                {rpcUrl}
              </code>
            </div>
          )}
          {explorerUrl && (
            <div className="flex items-center gap-3">
              <span className="text-sm text-gray-500 w-24">Explorer</span>
              <a
                href={explorerUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="text-sm text-forge-500 hover:underline"
              >
                {explorerUrl}
              </a>
            </div>
          )}
        </div>
      </div>

      {/* Modules */}
      <div className="bg-gray-900 rounded-xl border border-gray-800 p-6">
        <h2 className="text-lg font-semibold mb-4">Installed Modules</h2>
        <div className="grid grid-cols-2 gap-3">
          <ModuleCard name="Governance" version="1.0.0" active />
          <ModuleCard name="Gas Config" version="1.0.0" active />
          <ModuleCard name="Permissions" version="1.0.0" active />
          <ModuleCard name="Validator Manager" version="1.0.0" active />
          {config.modules.faucet && <ModuleCard name="Faucet" version="1.0.0" active />}
          {config.modules.bridge && <ModuleCard name="Bridge" version="1.0.0" active />}
          {config.modules.explorer && <ModuleCard name="Explorer" version="external" active />}
        </div>
      </div>
    </div>
  )
}

function StatCard({
  icon,
  label,
  value,
}: {
  icon: React.ReactNode
  label: string
  value: string
}) {
  return (
    <div className="bg-gray-900 rounded-xl border border-gray-800 p-4">
      <div className="flex items-center gap-2 text-gray-500 mb-2">
        {icon}
        <span className="text-xs uppercase">{label}</span>
      </div>
      <div className="text-2xl font-bold">{value}</div>
    </div>
  )
}

function ModuleCard({
  name,
  version,
  active,
}: {
  name: string
  version: string
  active: boolean
}) {
  return (
    <div className="flex items-center justify-between p-3 bg-gray-800/50 rounded-lg border border-gray-700">
      <div className="flex items-center gap-3">
        <div className={`w-2 h-2 rounded-full ${active ? 'bg-forge-500' : 'bg-gray-600'}`} />
        <span className="text-sm">{name}</span>
      </div>
      <span className="text-xs text-gray-500">v{version}</span>
    </div>
  )
}
