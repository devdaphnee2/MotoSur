/**
 * Entrées de menu.
 * permission: null  → visible par tous les admins connectés
 * permission: '...' → visible seulement avec cette permission
 */
const menuConfig = [
  { label: 'Tableau de bord', path: '/', icon: '🏠', permission: null },
  { label: 'Administrateurs', path: '/administrateurs', icon: '👤', permission: 'admins.manage' },
  { label: 'Rôles et permissions', path: '/roles', icon: '🔑', permission: 'roles.manage' },
  { label: 'Syndicats', path: '/syndicats', icon: '🤝', permission: 'syndicats.view' },
  { label: "Journal d'audit", path: '/journal', icon: '📜', permission: 'audit.view' },
]

export default menuConfig