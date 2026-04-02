import { useState, useCallback, useRef } from 'react'
import type { DeployStep } from '../types/chain'
import { deployChain } from '../lib/api'

export function useDeploy() {
  const [steps, setSteps] = useState<DeployStep[]>([])
  const [isDeploying, setIsDeploying] = useState(false)
  const [isComplete, setIsComplete] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [result, setResult] = useState<Record<string, unknown> | null>(null)
  const cleanupRef = useRef<(() => void) | null>(null)

  const startDeploy = useCallback((chainId: number) => {
    setIsDeploying(true)
    setIsComplete(false)
    setError(null)
    setSteps([])
    setResult(null)

    const cleanup = deployChain(
      chainId,
      (step) => {
        setSteps((prev) => {
          // Replace existing step or add new
          const idx = prev.findIndex((s) => s.step === step.step)
          if (idx >= 0) {
            const next = [...prev]
            next[idx] = step
            return next
          }
          return [...prev, step]
        })
        // Capture deploy result
        if (step.step === 'complete' && step.status === 'completed') {
          try {
            setResult(JSON.parse(step.message))
          } catch {
            // message is not JSON
          }
        }
      },
      (err) => {
        setError(err)
        setIsDeploying(false)
      },
      () => {
        setIsComplete(true)
        setIsDeploying(false)
      },
    )

    cleanupRef.current = cleanup
  }, [])

  const cancel = useCallback(() => {
    cleanupRef.current?.()
    setIsDeploying(false)
  }, [])

  return {
    steps,
    isDeploying,
    isComplete,
    error,
    result,
    startDeploy,
    cancel,
  }
}
