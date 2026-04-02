import { Header } from './components/common/Header'
import { WalletConnect } from './components/common/WalletConnect'
import { ModulePalette } from './components/Builder/ModulePalette'
import { Canvas } from './components/Builder/Canvas'
import { ChainPreview } from './components/Builder/ChainPreview'
import { ConsensusConfig } from './components/Modules/ConsensusConfig'
import { GasConfig } from './components/Modules/GasConfig'
import { PermissionsConfig } from './components/Modules/PermissionsConfig'
import { GovernanceConfig } from './components/Modules/GovernanceConfig'
import { BridgeConfig } from './components/Modules/BridgeConfig'
import { ExplorerConfig } from './components/Modules/ExplorerConfig'
import { FaucetConfig } from './components/Modules/FaucetConfig'
import { DeployButton } from './components/Deploy/DeployButton'
import { DeployProgress } from './components/Deploy/DeployProgress'
import { DeployResult } from './components/Deploy/DeployResult'
import { ChainDashboard } from './components/Dashboard/ChainDashboard'
import { useChainBuilder } from './hooks/useChainBuilder'
import { useDeploy } from './hooks/useDeploy'
import { createChain } from './lib/api'

export default function App() {
  const builder = useChainBuilder()
  const deploy = useDeploy()

  const handleDeploy = async () => {
    try {
      // Create chain in backend
      const chain = await createChain(builder.config)
      builder.setChainId(chain.chain_id)
      builder.setView('deploying')

      // Start SSE deploy stream
      deploy.startDeploy(chain.chain_id)
    } catch (err) {
      alert(err instanceof Error ? err.message : 'Deploy failed')
    }
  }

  // ─── Dashboard view ────────────────────────────────────────────
  if (builder.view === 'dashboard' && builder.chainId) {
    return (
      <div className="min-h-screen bg-gray-950">
        <Header onDashboard={() => builder.setView('builder')} />
        <ChainDashboard
          chainId={builder.chainId}
          config={builder.config}
          rpcUrl={deploy.result?.rpc_url as string | null}
          explorerUrl={deploy.result?.explorer_url as string | null}
        />
      </div>
    )
  }

  // ─── Deploy view ───────────────────────────────────────────────
  if (builder.view === 'deploying') {
    // Show result if complete
    if (deploy.isComplete && deploy.result) {
      return (
        <div className="min-h-screen bg-gray-950">
          <Header />
          <DeployResult
            result={deploy.result}
            chainName={builder.config.chain_name}
            tokenSymbol={builder.config.gas_token_symbol}
            onDashboard={() => builder.setView('dashboard')}
          />
        </div>
      )
    }

    // Show progress
    return (
      <div className="min-h-screen bg-gray-950">
        <Header />
        <DeployProgress steps={deploy.steps} chainName={builder.config.chain_name} />
      </div>
    )
  }

  // ─── Builder view (default) ────────────────────────────────────
  return (
    <div className="min-h-screen bg-gray-950 flex flex-col">
      <Header onDashboard={builder.chainId ? () => builder.setView('dashboard') : undefined} />

      <div className="flex-1 flex overflow-hidden">
        {/* Left: Module palette */}
        <ModulePalette
          enabledModules={builder.enabledModules}
          disabledModules={builder.disabledModules}
          activeModule={builder.activeModule}
          onSelectModule={builder.setActiveModule}
          onToggleModule={builder.toggleModule}
        />

        {/* Center: Canvas or config panel */}
        <div className="flex-1 flex overflow-hidden">
          {builder.activeModule ? (
            <div className="flex-1 overflow-y-auto p-8">
              <div className="max-w-lg mx-auto">
                {/* Admin wallet - always shown at top when no address set */}
                {!builder.config.admin_address && (
                  <div className="mb-6 p-4 bg-yellow-500/10 border border-yellow-500/30 rounded-xl">
                    <div className="text-sm text-yellow-400 mb-3">
                      Connect your wallet to set the admin address
                    </div>
                    <WalletConnect
                      onAddressChange={(addr) =>
                        builder.updateConfig({ admin_address: addr, validators: [addr] })
                      }
                    />
                  </div>
                )}

                {/* Chain name input */}
                {builder.activeModule === 'consensus' && (
                  <div className="mb-6">
                    <label className="text-sm font-medium text-gray-300 block mb-2">
                      Chain Name
                    </label>
                    <input
                      type="text"
                      value={builder.config.chain_name}
                      onChange={(e) => builder.updateConfig({ chain_name: e.target.value })}
                      placeholder="MyChain"
                      className="w-full bg-gray-800 border border-gray-700 rounded-lg px-3 py-2 text-lg font-medium focus:border-forge-500 focus:outline-none"
                    />
                  </div>
                )}

                {/* Module-specific config */}
                <ModuleConfigPanel
                  moduleId={builder.activeModule}
                  config={builder.config}
                  onChange={builder.updateConfig}
                />
              </div>
            </div>
          ) : (
            <Canvas
              modules={builder.modules}
              activeModule={builder.activeModule}
              chainName={builder.config.chain_name}
              onSelectModule={builder.setActiveModule}
            />
          )}
        </div>

        {/* Right: Chain preview */}
        <ChainPreview config={builder.config} />
      </div>

      {/* Bottom: Deploy button */}
      <DeployButton
        config={builder.config}
        onDeploy={handleDeploy}
        disabled={deploy.isDeploying}
      />
    </div>
  )
}

function ModuleConfigPanel({
  moduleId,
  config,
  onChange,
}: {
  moduleId: string
  config: Parameters<typeof ConsensusConfig>[0]['config']
  onChange: Parameters<typeof ConsensusConfig>[0]['onChange']
}) {
  switch (moduleId) {
    case 'consensus':
      return <ConsensusConfig config={config} onChange={onChange} />
    case 'gas_token':
      return <GasConfig config={config} onChange={onChange} />
    case 'permissions':
      return <PermissionsConfig config={config} onChange={onChange} />
    case 'governance':
      return <GovernanceConfig config={config} onChange={onChange} />
    case 'bridge':
      return <BridgeConfig config={config} onChange={onChange} />
    case 'explorer':
      return <ExplorerConfig />
    case 'faucet':
      return <FaucetConfig config={config} />
    default:
      return <div className="text-gray-500">Select a module to configure</div>
  }
}
