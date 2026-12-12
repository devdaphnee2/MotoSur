import { usePermissions } from './usePermissions'

/**
 * Affiche les enfants uniquement si l'utilisateur possède la permission demandée.
 * Si fallback est fourni, il est affiché à la place quand la permission manque.
 *
 * <PermissionGate permission="supervision.view">
 *   <SupervisionPage />
 * </PermissionGate>
 */
export default function PermissionGate({ permission, fallback = null, children }) {
  const { hasPermission } = usePermissions()

  if (!hasPermission(permission)) return fallback
  return children
}
