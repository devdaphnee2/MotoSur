import { NavLink } from 'react-router-dom'
import { usePermissions } from '../../features/auth/usePermissions'
import menuConfig from './menuConfig'
import styles from './Sidebar.module.scss'

export default function Sidebar() {
  const { hasPermission } = usePermissions()

  // Filtrer les entrées selon les permissions de l'utilisateur
  const visibleItems = menuConfig.filter(
    (item) => item.permission === null || hasPermission(item.permission)
  )

  return (
    <aside className={styles.sidebar}>
      <div className={styles.brand}>
        <span className={styles.brandIcon}>🏍️</span>
        <span className={styles.brandName}>MotoSûr</span>
      </div>
      <nav className={styles.nav}>
        {visibleItems.map((item) => (
          <NavLink
            key={item.path}
            to={item.path}
            end={item.path === '/'}
            className={({ isActive }) =>
              `${styles.navItem} ${isActive ? styles.active : ''}`
            }
          >
            {item.icon && <span className={styles.icon}>{item.icon}</span>}
            {item.label}
          </NavLink>
        ))}
      </nav>
    </aside>
  )
}
