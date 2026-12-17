import { useNavigate } from 'react-router-dom'
import { useAuth } from '../../features/auth/AuthContext'
import { logout } from '../../features/auth/authService'
import styles from './Header.module.scss'

export default function Header({ title = 'MotoSûr' }) {
  const { user, signOut } = useAuth()
  const navigate = useNavigate()

  async function handleLogout() {
    try {
      await logout()
    } catch {
      // Si l'API est inaccessible on déconnecte quand même localement
    } finally {
      signOut()
      navigate('/login', { replace: true })
    }
  }

  return (
    <header className={styles.header}>
      <h1 className={styles.title}>{title}</h1>
      {user && (
        <div className={styles.userArea}>
          <span className={styles.userName}>
            {user.first_name} {user.last_name}
          </span>
          <span className={styles.role}>
            {user.roles?.[0] === 'super_admin' ? 'Super administrateur' : 'Administrateur'}
          </span>
          <button className={styles.logoutBtn} onClick={handleLogout}>
            <span>Déconnexion</span>
          </button>
        </div>
      )}
    </header>
  )
}
