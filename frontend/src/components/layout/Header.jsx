import styles from './Header.module.css'

export default function Header({ title = 'MotoSûr' }) {
  return (
    <header className={styles.header}>
      <h1 className={styles.title}>{title}</h1>
    </header>
  )
}
