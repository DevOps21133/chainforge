import type { BuilderModule } from '../../types/chain'

interface CanvasProps {
  modules: BuilderModule[]
  activeModule: string | null
  chainName: string
  onSelectModule: (id: string) => void
}

export function Canvas({ modules, activeModule, chainName, onSelectModule }: CanvasProps) {
  const enabledModules = modules.filter((m) => m.enabled)

  return (
    <div className="flex-1 overflow-auto p-8">
      <div className="max-w-2xl mx-auto">
        {/* Chain name header */}
        <div className="text-center mb-8">
          <h1 className="text-2xl font-bold text-white">{chainName || 'Your Chain'}</h1>
          <p className="text-sm text-gray-500 mt-1">
            {enabledModules.length} modules active
          </p>
        </div>

        {/* Visual chain representation */}
        <div className="space-y-3">
          {enabledModules.map((mod, i) => (
            <div key={mod.id}>
              <button
                onClick={() => onSelectModule(mod.id)}
                className={`w-full p-4 rounded-xl border-2 transition-all text-left ${
                  activeModule === mod.id
                    ? 'border-forge-500 bg-forge-500/5 shadow-lg shadow-forge-500/10'
                    : 'border-gray-700 bg-gray-800/50 hover:border-gray-600'
                }`}
              >
                <div className="flex items-center gap-4">
                  <div
                    className={`w-10 h-10 rounded-xl flex items-center justify-center text-lg font-bold ${
                      activeModule === mod.id
                        ? 'bg-forge-500 text-black'
                        : 'bg-gray-700 text-gray-300'
                    }`}
                  >
                    {mod.label[0]}
                  </div>
                  <div className="flex-1">
                    <div className="font-medium">{mod.label}</div>
                    <div className="text-sm text-gray-500">{mod.description}</div>
                  </div>
                  <div className="flex items-center gap-2">
                    {mod.required && (
                      <span className="text-[10px] bg-gray-700 text-gray-400 px-2 py-0.5 rounded-full uppercase">
                        Core
                      </span>
                    )}
                    <div className={`w-2 h-2 rounded-full ${mod.enabled ? 'bg-forge-500' : 'bg-gray-600'}`} />
                  </div>
                </div>
              </button>
              {/* Connection line */}
              {i < enabledModules.length - 1 && (
                <div className="flex justify-center py-1">
                  <div className="w-px h-4 bg-gray-700" />
                </div>
              )}
            </div>
          ))}
        </div>
      </div>
    </div>
  )
}
