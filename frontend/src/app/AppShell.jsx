import { Routes, Route } from 'react-router-dom'
import Sidebar from '../components/layout/Sidebar'
import Header from '../components/layout/Header'
import HealthPage from '../pages/HealthPage'
import ProtectedRoute from '../features/auth/ProtectedRoute'
import ApplicationsListPage from '../features/applications/ApplicationsListPage'
import ApplicationDetailPage from '../features/applications/ApplicationDetailPage'
import styles from './App.module.css'
import ApplicationHistoryPage from '../features/applications/ApplicationHistoryPage'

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
            <Route
              path="/applications"
              element={
                <ProtectedRoute permission="applications.view">
                  <ApplicationsListPage />
                </ProtectedRoute>
              }
            />
            <Route
              path="/applications/:id"
              element={
                <ProtectedRoute permission="applications.view">
                  <ApplicationDetailPage />
                </ProtectedRoute>
              }
            />
            <Route
              path="/applications/history"
              element={
                <ProtectedRoute permission="applications.view">
                  <ApplicationHistoryPage />
                </ProtectedRoute>
              }
            />
            {/* Les routes des prochaines tâches s'ajoutent ici */}
          </Routes>
        </main>
      </div>
    </div>
  )
}