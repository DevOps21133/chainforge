import { Hexagon } from 'lucide-react'

interface HeaderProps {
  onDashboard?: () => void
}

export function Header({ onDashboard }: HeaderProps) {
  return (
    <header className="border-b border-gray-800 bg-gray-950/80 backdrop-blur-sm sticky top-0 z-50">
      <div className="max-w-7xl mx-auto px-4 h-14 flex items-center justify-between">
        <div className="flex items-center gap-2">
          <Hexagon className="w-7 h-7 text-forge-500" />
          <span className="text-lg font-bold tracking-tight">
            Chain<span className="text-forge-500">Forge</span>
          </span>
        </div>
        <nav className="flex items-center gap-4">
          {onDashboard && (
            <button
              onClick={onDashboard}
              className="text-sm text-gray-400 hover:text-white transition-colors"
            >
              My Chains
            </button>
          )}
          <WalletButton />
        </nav>
      </div>
    </header>
  )
}

function WalletButton() {
  const connect = async () => {
    if (typeof window.ethereum !== 'undefined') {
      try {
        await window.ethereum.request({ method: 'eth_requestAccounts' })
      } catch {
        // User rejected
      }
    } else {
      alert('Install MetaMask to connect your wallet')
    }
  }

  return (
    <button
      onClick={connect}
      className="px-3 py-1.5 text-sm bg-gray-800 hover:bg-gray-700 rounded-lg border border-gray-700 transition-colors"
    >
      Connect Wallet
    </button>
  )
}
