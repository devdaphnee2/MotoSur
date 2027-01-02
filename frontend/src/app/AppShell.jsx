import { Routes, Route } from 'react-router-dom'
import Sidebar from '../components/layout/Sidebar'
import Header from '../components/layout/Header'
import HealthPage from '../pages/HealthPage'
import styles from './App.module.scss'

/**
 * Coquille des pages protégées : sidebar + header + contenu.
 * Les nouvelles pages s'ajoutent ici au fil des tâches.
 */
export default function AppShell() {
  return (
    <div className={styles.layout}>
      <Sidebar />
      <div className={styles.main}>
        <Header />
        <main className={styles.content}>
          <Routes>
            <Route path="/" element={<HealthPage />} />
            {/* Les routes des prochaines tâches s'ajoutent ici */}
          </Routes>
        </main>
      </div>
    </div>
  )
}
