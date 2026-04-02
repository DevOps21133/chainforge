import { Plus, Minus } from 'lucide-react'
import type { BuilderModule } from '../../types/chain'

interface ModulePaletteProps {
  enabledModules: BuilderModule[]
  disabledModules: BuilderModule[]
  activeModule: string | null
  onSelectModule: (id: string) => void
  onToggleModule: (id: string) => void
}

export function ModulePalette({
  enabledModules,
  disabledModules,
  activeModule,
  onSelectModule,
  onToggleModule,
}: ModulePaletteProps) {
  return (
    <div className="w-64 border-r border-gray-800 bg-gray-900/50 overflow-y-auto">
      <div className="p-4">
        <h2 className="text-xs font-semibold text-gray-400 uppercase tracking-wider mb-3">
          Active Modules
        </h2>
        <div className="space-y-2">
          {enabledModules.map((mod) => (
            <ModuleItem
              key={mod.id}
              module={mod}
              isActive={activeModule === mod.id}
              onSelect={() => onSelectModule(mod.id)}
              onToggle={() => onToggleModule(mod.id)}
            />
          ))}
        </div>

        {disabledModules.length > 0 && (
          <>
            <h2 className="text-xs font-semibold text-gray-400 uppercase tracking-wider mt-6 mb-3">
              Available Modules
            </h2>
            <div className="space-y-2">
              {disabledModules.map((mod) => (
                <button
                  key={mod.id}
                  onClick={() => onToggleModule(mod.id)}
                  className="w-full flex items-center gap-3 p-3 rounded-lg border border-dashed border-gray-700 hover:border-forge-500/50 hover:bg-gray-800/50 transition-all group"
                >
                  <Plus className="w-4 h-4 text-gray-500 group-hover:text-forge-500" />
                  <div className="text-left">
                    <div className="text-sm text-gray-400 group-hover:text-gray-200">
                      {mod.label}
                    </div>
                    <div className="text-xs text-gray-600">{mod.description}</div>
                  </div>
                </button>
              ))}
            </div>
          </>
        )}
      </div>
    </div>
  )
}

function ModuleItem({
  module,
  isActive,
  onSelect,
  onToggle,
}: {
  module: BuilderModule
  isActive: boolean
  onSelect: () => void
  onToggle: () => void
}) {
  return (
    <div
      className={`flex items-center gap-3 p-3 rounded-lg border cursor-pointer transition-all ${
        isActive
          ? 'border-forge-500 bg-forge-500/10 shadow-lg shadow-forge-500/5'
          : 'border-gray-700 hover:border-gray-600 bg-gray-800/30'
      }`}
      onClick={onSelect}
    >
      <div
        className={`w-8 h-8 rounded-lg flex items-center justify-center text-sm font-bold ${
          isActive ? 'bg-forge-500 text-black' : 'bg-gray-700 text-gray-300'
        }`}
      >
        {module.label[0]}
      </div>
      <div className="flex-1 min-w-0">
        <div className="text-sm font-medium truncate">{module.label}</div>
        <div className="text-xs text-gray-500 truncate">{module.description}</div>
      </div>
      {!module.required && (
        <button
          onClick={(e) => {
            e.stopPropagation()
            onToggle()
          }}
          className="p-1 hover:bg-gray-700 rounded"
          title="Remove module"
        >
          <Minus className="w-3 h-3 text-gray-500" />
        </button>
      )}
      {module.required && (
        <span className="text-[10px] text-gray-600 uppercase">Required</span>
      )}
    </div>
  )
}
