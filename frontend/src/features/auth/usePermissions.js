import { useAuth } from './AuthContext'

/**
 * Retourne des helpers pour vérifier les permissions et rôles de l'utilisateur connecté.
 *
 * hasPermission('supervision.view')  → true/false
 * hasRole('admin')                   → true/false
 * hasAnyRole(['admin','super_admin']) → true/false
 */
export function usePermissions() {
  const { user } = useAuth()

  const permissions = user?.permissions ?? []
  const roles = user?.roles ?? []

  function hasPermission(permission) {
    return permissions.includes(permission)
  }

  function hasRole(role) {
    return roles.includes(role)
  }

  function hasAnyRole(roleList) {
    return roleList.some((r) => roles.includes(r))
  }

  return { hasPermission, hasRole, hasAnyRole }
}
