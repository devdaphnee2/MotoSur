import { useState } from 'react'
import { NavLink } from 'react-router-dom'
import { usePermissions } from '../../features/auth/usePermissions'
import menuConfig from './menuConfig'
import styles from './Sidebar.module.scss'

export default function Sidebar() {
  const { hasPermission } = usePermissions()
  const [isOpen, setIsOpen] = useState(false)

  // Filtrer les entrées selon les permissions de l'utilisateur
  const visibleItems = menuConfig.filter(
    (item) => item.permission === null || hasPermission(item.permission)
  )

  const toggleSidebar = () => setIsOpen(!isOpen)
  const closeSidebar = () => setIsOpen(false)

  return (
    <>
      {/* Bouton toggle pour mobile */}
      <button 
        className={styles.mobileToggle} 
        onClick={toggleSidebar}
        aria-label="Toggle menu"
      >
        ☰
      </button>

      {/* Overlay pour mobile */}
      <div 
        className={`${styles.overlay} ${isOpen ? styles.visible : ''}`}
        onClick={closeSidebar}
      />

      {/* Sidebar */}
      <aside className={`${styles.sidebar} ${isOpen ? styles.open : ''}`}>
        {/* Bouton fermer pour mobile */}
        <button 
          className={styles.closeMobile} 
          onClick={closeSidebar}
          aria-label="Close menu"
        >
          ✕
        </button>

        <div className={styles.brand}>
          <img src="/images/logo-moto.svg" alt="MotoSûr" className={styles.brandIcon} />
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
              onClick={closeSidebar} // Fermer la sidebar après clic sur mobile
            >
              {item.icon && <span className={styles.icon}>{item.icon}</span>}
              {item.label}
            </NavLink>
          ))}
        </nav>
      </aside>
    </>
  )
}
