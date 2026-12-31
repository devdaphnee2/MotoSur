import styles from './admin.module.scss'

// Barre de titre bleu nuit, avec le bouton d'action de la page à droite
export default function PageHeader({ title, subtitle, children }) {
  return (
    <header className={styles.pageHeader}>
      <div>
        <h2>{title}</h2>
        {subtitle && <p>{subtitle}</p>}
      </div>
      {children && <div className={styles.pageHeaderActions}>{children}</div>}
    </header>
  )
}