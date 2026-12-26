/**
 * Entrées de menu.
 * permission: null  → visible par tous les admins connectés
 * permission: '...' → visible seulement avec cette permission
 */
const menuConfig = [
  { label: 'Tableau de bord', path: '/', icon: '🏠', permission: null },
  { label: 'Administrateurs', path: '/administrateurs', icon: '👤', permission: 'admins.manage' },
  { label: 'Syndicats', path: '/syndicats', icon: '🤝', permission: 'syndicats.view' },
]

export default menuConfig