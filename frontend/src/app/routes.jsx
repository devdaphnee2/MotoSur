import { Routes, Route } from 'react-router-dom'
import LoginPage from '../features/auth/LoginPage'
import ForbiddenPage from '../pages/ForbiddenPage'
import HealthPage from '../pages/HealthPage'
import ProtectedRoute from '../features/auth/ProtectedRoute'
import AppShell from './AppShell'

/**
 * Routes de l'application.
 *
 * Routes publiques  : /login, /403
 * Routes protégées : tout le reste (wrappé dans AppShell + ProtectedRoute)
 *
 * Les futures routes s'ajoutent dans le groupe protégé.
 */
export default function AppRoutes() {
  return (
    <Routes>
      {/* Routes publiques */}
      <Route path="/login" element={<LoginPage />} />
      <Route path="/403" element={<ForbiddenPage />} />

      {/* Routes protégées — avec mise en page (sidebar + header) */}
      <Route
        path="/*"
        element={
          <ProtectedRoute>
            <AppShell />
          </ProtectedRoute>
        }
      />
    </Routes>
  )
}
