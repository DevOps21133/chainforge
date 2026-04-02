export function ExplorerConfig() {
  return (
    <div className="space-y-6">
      <div>
        <h3 className="text-lg font-semibold mb-1">Block Explorer</h3>
        <p className="text-sm text-gray-500">Blockscout explorer for your chain</p>
      </div>

      <div className="p-4 bg-gray-800/50 rounded-lg border border-gray-700">
        <div className="text-sm text-gray-300 mb-2">Included features:</div>
        <ul className="space-y-2 text-sm text-gray-400">
          <li className="flex items-center gap-2">
            <span className="text-forge-500">+</span> Transaction search and details
          </li>
          <li className="flex items-center gap-2">
            <span className="text-forge-500">+</span> Address balance and history
          </li>
          <li className="flex items-center gap-2">
            <span className="text-forge-500">+</span> Block details and validator info
          </li>
          <li className="flex items-center gap-2">
            <span className="text-forge-500">+</span> Contract verification (Solidity)
          </li>
          <li className="flex items-center gap-2">
            <span className="text-forge-500">+</span> Token tracking (ERC-20, ERC-721)
          </li>
          <li className="flex items-center gap-2">
            <span className="text-forge-500">+</span> API for external integrations
          </li>
        </ul>
      </div>

      <p className="text-xs text-gray-600">
        Powered by Blockscout. Automatically configured for your chain.
      </p>
    </div>
  )
}
