import { useState, useEffect, useRef } from 'react'
import type { ChainStatus } from '../types/chain'
import { getChainStatus } from '../lib/api'

export function useChainStatus(chainId: number | null, pollInterval = 5000) {
  const [status, setStatus] = useState<ChainStatus | null>(null)
  const [loading, setLoading] = useState(false)
  const intervalRef = useRef<number | null>(null)

  useEffect(() => {
    if (!chainId) return

    const fetchStatus = async () => {
      setLoading(true)
      try {
        const s = await getChainStatus(chainId)
        setStatus(s)
      } catch {
        // Silently fail — chain might not be deployed yet
      } finally {
        setLoading(false)
      }
    }

    fetchStatus()
    intervalRef.current = window.setInterval(fetchStatus, pollInterval)

    return () => {
      if (intervalRef.current) window.clearInterval(intervalRef.current)
    }
  }, [chainId, pollInterval])

  return { status, loading }
}
