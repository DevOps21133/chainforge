import { Copy, ExternalLink } from 'lucide-react'
import { useState } from 'react'

interface DeployResultProps {
  result: Record<string, unknown>
  chainName: string
  tokenSymbol: string
  onDashboard: () => void
}

export function DeployResult({ result, chainName, tokenSymbol, onDashboard }: DeployResultProps) {
  const chainId = result.chain_id as number
  const rpcUrl = result.rpc_url as string
  const wsUrl = result.ws_url as string
  const explorerUrl = result.explorer_url as string | null

  const addToMetaMask = async () => {
    if (typeof window.ethereum === 'undefined') {
      alert('Install MetaMask to add this network')
      return
    }
    try {
      await window.ethereum.request({
        method: 'wallet_addEthereumChain',
        params: [
          {
            chainId: `0x${chainId.toString(16)}`,
            chainName,
            rpcUrls: [rpcUrl],
            nativeCurrency: {
              name: tokenSymbol,
              symbol: tokenSymbol,
              decimals: 18,
            },
            blockExplorerUrls: explorerUrl ? [explorerUrl] : undefined,
          },
        ],
      })
    } catch (err) {
      console.error('Failed to add network:', err)
    }
  }

  return (
    <div className="min-h-screen flex items-center justify-center p-8">
      <div className="max-w-lg w-full text-center">
        {/* Success indicator */}
        <div className="w-20 h-20 mx-auto mb-6 rounded-full bg-forge-500/20 flex items-center justify-center">
          <div className="w-12 h-12 rounded-full bg-forge-500 flex items-center justify-center animate-pulse-slow">
            <span className="text-2xl text-black font-bold">{chainName[0]}</span>
          </div>
        </div>

        <h2 className="text-2xl font-bold mb-2">{chainName} is running!</h2>
        <p className="text-gray-500 mb-8">Your blockchain is live and ready to use</p>

        {/* Endpoints */}
        <div className="space-y-3 text-left mb-8">
          <EndpointRow label="RPC URL" value={rpcUrl} />
          <EndpointRow label="WebSocket" value={wsUrl} />
          {explorerUrl && <EndpointRow label="Explorer" value={explorerUrl} link />}
          <EndpointRow label="Chain ID" value={String(chainId)} />
        </div>

        {/* Actions */}
        <div className="flex gap-3">
          <button
            onClick={addToMetaMask}
            className="flex-1 flex items-center justify-center gap-2 px-4 py-3 bg-orange-500 hover:bg-orange-400 text-white font-medium rounded-xl transition-colors"
          >
            Add to MetaMask
          </button>
          <button
            onClick={onDashboard}
            className="flex-1 flex items-center justify-center gap-2 px-4 py-3 bg-forge-500 hover:bg-forge-400 text-black font-medium rounded-xl transition-colors"
          >
            Dashboard
          </button>
        </div>
      </div>
    </div>
  )
}

function EndpointRow({
  label,
  value,
  link,
}: {
  label: string
  value: string
  link?: boolean
}) {
  const [copied, setCopied] = useState(false)

  const copy = () => {
    navigator.clipboard.writeText(value)
    setCopied(true)
    setTimeout(() => setCopied(false), 2000)
  }

  return (
    <div className="flex items-center gap-3 p-3 bg-gray-800/50 rounded-lg border border-gray-700">
      <span className="text-sm text-gray-500 w-20 shrink-0">{label}</span>
      <span className="text-sm font-mono text-gray-200 truncate flex-1">{value}</span>
      <div className="flex items-center gap-1 shrink-0">
        {link && (
          <a
            href={value}
            target="_blank"
            rel="noopener noreferrer"
            className="p-1.5 hover:bg-gray-700 rounded"
          >
            <ExternalLink className="w-3.5 h-3.5 text-gray-500" />
          </a>
        )}
        <button onClick={copy} className="p-1.5 hover:bg-gray-700 rounded">
          <Copy className="w-3.5 h-3.5 text-gray-500" />
          {copied && (
            <span className="absolute -mt-8 ml-[-20px] text-xs text-forge-500 bg-gray-900 px-2 py-1 rounded">
              Copied!
            </span>
          )}
        </button>
      </div>
    </div>
  )
}
