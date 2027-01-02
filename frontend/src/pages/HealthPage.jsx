import { useEffect, useState } from 'react'
import { checkHealth } from '../services/healthService'
import styles from './HealthPage.module.scss'

export default function HealthPage() {
  const [status, setStatus] = useState('loading') // 'loading' | 'ok' | 'error'
  const [message, setMessage] = useState('')

  useEffect(() => {
    checkHealth()
      .then((data) => {
        setStatus('ok')
        setMessage(data.message || 'API connectée')
      })
      .catch(() => {
        setStatus('error')
        setMessage("Impossible de joindre l'API. Vérifiez que Laravel est démarré sur le port 8000.")
      })
  }, [])

  return (
    <div className={styles.container}>
      <div className={`${styles.card} ${styles[status]}`}>
        <span className={styles.icon}>
          {status === 'loading' && '⏳'}
          {status === 'ok' && '✅'}
          {status === 'error' && '❌'}
        </span>
        <p className={styles.message}>
          {status === 'loading' ? 'Vérification de la connexion à l\'API...' : message}
        </p>
        {status === 'error' && (
          <p className={styles.hint}>
            Lancez le backend avec : <code>php artisan serve</code>
          </p>
        )}
      </div>
    </div>
  )
}
