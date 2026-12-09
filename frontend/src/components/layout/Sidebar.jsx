import { NavLink } from 'react-router-dom'
import styles from './Sidebar.module.css'

// Les entrées de menu seront enrichies tâche par tâche (T06 ajoutera les gardes de permission)
const menuItems = [
  { label: 'Tableau de bord', path: '/' },
]

export default function Sidebar() {
  return (
    <aside className={styles.sidebar}>
      <div className={styles.brand}>
        <span className={styles.brandIcon}>🏍️</span>
        <span className={styles.brandName}>MotoSûr</span>
      </div>
      <nav className={styles.nav}>
        {menuItems.map((item) => (
          <NavLink
            key={item.path}
            to={item.path}
            className={({ isActive }) =>
              `${styles.navItem} ${isActive ? styles.active : ''}`
            }
          >
            {item.label}
          </NavLink>
        ))}
      </nav>
    </aside>
  )
}
