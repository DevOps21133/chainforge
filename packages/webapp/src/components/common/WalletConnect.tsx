import { useState, useEffect } from 'react'
import { Wallet } from 'lucide-react'

interface WalletConnectProps {
  onAddressChange: (address: string) => void
}

export function WalletConnect({ onAddressChange }: WalletConnectProps) {
  const [address, setAddress] = useState<string>('')
  const [connected, setConnected] = useState(false)

  useEffect(() => {
    checkConnection()
  }, [])

  const checkConnection = async () => {
    if (typeof window.ethereum === 'undefined') return
    try {
      const accounts = await window.ethereum.request({ method: 'eth_accounts' }) as string[]
      if (accounts.length > 0) {
        setAddress(accounts[0])
        setConnected(true)
        onAddressChange(accounts[0])
      }
    } catch {
      // Not connected
    }
  }

  const connect = async () => {
    if (typeof window.ethereum === 'undefined') {
      alert('Install MetaMask to connect your wallet')
      return
    }
    try {
      const accounts = await window.ethereum.request({
        method: 'eth_requestAccounts',
      }) as string[]
      if (accounts.length > 0) {
        setAddress(accounts[0])
        setConnected(true)
        onAddressChange(accounts[0])
      }
    } catch {
      // User rejected
    }
  }

  if (connected) {
    return (
      <div className="flex items-center gap-2 px-3 py-2 bg-gray-800/50 rounded-lg border border-gray-700">
        <div className="w-2 h-2 rounded-full bg-forge-500" />
        <span className="text-sm text-gray-300 font-mono">
          {address.slice(0, 6)}...{address.slice(-4)}
        </span>
      </div>
    )
  }

  return (
    <button
      onClick={connect}
      className="flex items-center gap-2 px-4 py-2 bg-forge-500 hover:bg-forge-600 text-black font-medium rounded-lg transition-colors"
    >
      <Wallet className="w-4 h-4" />
      Connect Wallet
    </button>
  )
}
