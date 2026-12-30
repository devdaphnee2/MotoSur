import { Routes, Route } from 'react-router-dom'
import Sidebar from '../components/layout/Sidebar'
import Header from '../components/layout/Header'
import HealthPage from '../pages/HealthPage'
import ProtectedRoute from '../features/auth/ProtectedRoute'
import AdminsPage from '../features/admin-management/AdminsPage'
import RolesPermissionsPage from '../features/admin-management/RolesPermissionsPage'
import SyndicatsPage from '../features/admin-management/SyndicatsPage'
import AuditLogsPage from '../features/audit/AuditLogsPage'
import styles from './App.module.scss'

/**
 * Coquille des pages protégées : sidebar + header + contenu.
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
              path="/administrateurs"
              element={
                <ProtectedRoute permission="admins.manage">
                  <AdminsPage />
                </ProtectedRoute>
              }
            />
            <Route
              path="/roles"
              element={
                <ProtectedRoute permission="roles.manage">
                  <RolesPermissionsPage />
                </ProtectedRoute>
              }
            />
            <Route
              path="/syndicats"
              element={
                <ProtectedRoute permission="syndicats.view">
                  <SyndicatsPage />
                </ProtectedRoute>
              }
            />
            <Route
              path="/journal"
              element={
                <ProtectedRoute permission="audit.view">
                  <AuditLogsPage />
                </ProtectedRoute>
              }
            />
          </Routes>
        </main>
      </div>
    </div>
  )
}