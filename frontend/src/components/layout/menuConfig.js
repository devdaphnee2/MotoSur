/**
 * Configuration des entrées de menu.
 * permission: null  → visible par tous les utilisateurs admin/super_admin connectés
 * permission: '...' → visible uniquement si l'utilisateur possède cette permission
 *
 * Ce fichier sera enrichi à chaque tâche qui ajoute une page.
 */
const menuConfig = [
  {
    label: 'Tableau de bord',
    path: '/',
    icon: '🏠',
    permission: null,
  },
  {
    label: 'Candidatures',
    path: '/applications',
    icon: '📄',
    permission: 'applications.view',
  },
]

export default menuConfig
