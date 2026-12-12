import { Navigate, useLocation } from 'react-router-dom'
import { useAuth } from './AuthContext'
import { usePermissions } from './usePermissions'

/**
 * Protège une route :
 *  - Redirige vers /login si non connecté
 *  - Redirige vers /403 si le rôle admin/super_admin est absent
 *  - Redirige vers /403 si une permission spécifique est requise et absente
 *
 * <ProtectedRoute permission="supervision.view">
 *   <SupervisionPage />
 * </ProtectedRoute>
 */
export default function ProtectedRoute({ permission, children }) {
  const { user, loading } = useAuth()
  const { hasAnyRole, hasPermission } = usePermissions()
  const location = useLocation()

  if (loading) return null

  if (!user) {
    return <Navigate to="/login" state={{ from: location }} replace />
  }

  // L'interface web est réservée aux admins et super admins
  if (!hasAnyRole(['admin', 'super_admin'])) {
    return <Navigate to="/403" replace />
  }

  // Vérification d'une permission spécifique si demandée
  if (permission && !hasPermission(permission)) {
    return <Navigate to="/403" replace />
  }

  return children
}
