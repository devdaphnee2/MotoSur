import { useNavigate } from 'react-router-dom'
import styles from './ForbiddenPage.module.scss'

export default function ForbiddenPage() {
  const navigate = useNavigate()

  return (
    <div className={styles.page}>
      <div className={styles.card}>
        <span className={styles.code}>403</span>
        <h1 className={styles.title}>Accès refusé</h1>
        <p className={styles.message}>
          Vous ne disposez pas des permissions nécessaires pour accéder à cette page.
        </p>
        <button className={styles.button} onClick={() => navigate('/')}>
          Retour au tableau de bord
        </button>
      </div>
    </div>
  )
}
