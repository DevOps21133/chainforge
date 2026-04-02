import { useState, useCallback } from 'react'
import type { ChainConfig, BuilderModule } from '../types/chain'
import { defaultChainConfig, availableModules } from '../lib/defaults'

export type BuilderView = 'builder' | 'deploying' | 'dashboard'

export function useChainBuilder() {
  const [config, setConfig] = useState<ChainConfig>({ ...defaultChainConfig })
  const [modules, setModules] = useState<BuilderModule[]>(() =>
    availableModules.map((m) => ({ ...m }))
  )
  const [activeModule, setActiveModule] = useState<string | null>('consensus')
  const [view, setView] = useState<BuilderView>('builder')
  const [chainId, setChainId] = useState<number | null>(null)

  const updateConfig = useCallback((updates: Partial<ChainConfig>) => {
    setConfig((prev) => ({ ...prev, ...updates }))
  }, [])

  const toggleModule = useCallback((moduleId: string) => {
    setModules((prev) =>
      prev.map((m) => {
        if (m.id === moduleId && !m.required) {
          const enabled = !m.enabled
          // Also update the chain config modules
          setConfig((cfg) => ({
            ...cfg,
            modules: {
              ...cfg.modules,
              [m.name === 'bridge' ? 'bridge' : m.name === 'explorer' ? 'explorer' : m.name === 'faucet' ? 'faucet' : m.name]:
                enabled,
            },
          }))
          return { ...m, enabled }
        }
        return m
      })
    )
  }, [])

  const enabledModules = modules.filter((m) => m.enabled)
  const disabledModules = modules.filter((m) => !m.enabled && !m.required)

  return {
    config,
    updateConfig,
    modules,
    enabledModules,
    disabledModules,
    toggleModule,
    activeModule,
    setActiveModule,
    view,
    setView,
    chainId,
    setChainId,
  }
}
