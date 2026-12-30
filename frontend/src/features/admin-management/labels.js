// Tous les textes affichés à l'administrateur, en français simple.

export const ROLE_LABELS = {
  admin: 'Administrateur',
  super_admin: 'Super administrateur',
}

export const STATUS_LABELS = {
  active: 'Actif',
  suspended: 'Suspendu',
  pending: 'En attente',
}

export const MODULE_LABELS = {
  applications: 'Candidatures des conducteurs',
  syndicats: 'Syndicats',
  admins: 'Comptes administrateurs',
  roles: 'Rôles et permissions',
  audit: "Journal d'audit",
  settings: 'Paramètres de la plateforme',
  tariffs: 'Tarifs',
  supervision: 'Supervision sur la carte',
  alerts: 'Alertes SOS et incidents',
  complaints: 'Plaintes',
  rides: 'Courses',
  clients: 'Clients',
  drivers: 'Conducteurs',
  ratings: 'Évaluations',
  payments: 'Paiements',
  stats: 'Statistiques',
  observations: 'Observations aux présidents',
}

export const PERMISSION_LABELS = {
  'applications.view': 'Consulter les candidatures des conducteurs',
  'applications.view_documents': 'Voir les documents des candidats (CNI, permis, carte grise)',
  'applications.decide': 'Accepter ou rejeter une candidature',
  'syndicats.view': 'Consulter la liste des syndicats',
  'syndicats.manage': 'Créer, modifier et supprimer les syndicats, désigner les présidents',
  'admins.manage': 'Créer, modifier, suspendre et supprimer les comptes administrateurs',
  'roles.manage': 'Modifier les droits de chaque rôle',
  'audit.view': "Consulter le journal d'audit",
  'settings.manage': 'Modifier les paramètres de la plateforme',
  'tariffs.view': 'Consulter les tarifs',
  'tariffs.manage': 'Modifier les tarifs et les zones',
  'supervision.view': 'Voir les conducteurs sur la carte de supervision',
  'supervision.view_active_rides': 'Voir les courses en cours sur la carte',
  'supervision.view_all_regions': 'Superviser toutes les régions',
  'alerts.view': 'Consulter les alertes SOS et les incidents',
  'alerts.handle': 'Prendre en charge et traiter les alertes SOS',
  'complaints.view': 'Consulter les plaintes',
  'complaints.handle': 'Répondre aux plaintes et changer leur statut',
  'rides.view': 'Consulter les courses',
  'clients.view': 'Consulter les profils des clients',
  'drivers.view': 'Consulter les profils des conducteurs',
  'ratings.view': 'Consulter les évaluations',
  'payments.view': 'Consulter les paiements',
  'stats.view': 'Consulter les statistiques',
  'stats.view_global': 'Consulter les statistiques de tout le pays',
  'observations.create': 'Envoyer des observations aux présidents de syndicat',
}

// Si une nouvelle permission est ajoutée côté serveur sans texte ici,
// on affiche son nom technique : pensez à l'ajouter dans ce fichier.
export const permissionLabel = (name) => PERMISSION_LABELS[name] ?? name
export const moduleLabel = (name) => MODULE_LABELS[name] ?? name

export const ACTION_LABELS = {
  'admin.created': "Création d'un administrateur",
  'admin.updated': "Modification d'un administrateur",
  'admin.status_changed': "Changement de statut d'un administrateur",
  'admin.deleted': "Suppression d'un administrateur",
  'role.permissions_updated': "Modification des droits d'un rôle",
}
export const actionLabel = (action) => ACTION_LABELS[action] ?? action

const FIELD_LABELS = {
  first_name: 'Prénom',
  last_name: 'Nom',
  phone: 'Téléphone',
  email: 'E-mail',
  region_id: 'Région',
  status: 'Nouveau statut',
  roles: 'Rôle',
}

const humanize = (key) => {
  const text = key.replace(/_/g, ' ')
  return text.charAt(0).toUpperCase() + text.slice(1)
}

function formatValue(key, value) {
  if (value === null || value === undefined || value === '') return 'aucun'
  if (key === 'status') return STATUS_LABELS[value] ?? value
  if (key === 'roles') return [].concat(value).map((r) => ROLE_LABELS[r] ?? r).join(', ')
  if (key === 'region_id') return `n°${value}`
  if (typeof value === 'boolean') return value ? 'Oui' : 'Non'
  if (Array.isArray(value)) return value.join(', ')
  if (typeof value === 'object') return Object.values(value).join(', ')
  return String(value)
}

/**
 * Transforme les détails techniques d'une entrée du journal en lignes lisibles :
 * [{ label, value }] ou [{ label, items: [...] }]. Aucun mot de passe n'est jamais montré.
 */
export function detailLines(details) {
  if (!details) return []
  const lines = []

  for (const [key, value] of Object.entries(details)) {
    if (key === 'password_confirmation') continue

    if (key === 'password') {
      lines.push({ label: 'Mot de passe', value: 'modifié' })
    } else if (key === 'permissions') {
      lines.push({
        label: `Droits accordés (${value.length})`,
        items: value.length ? value.map(permissionLabel) : ['Aucun droit'],
      })
    } else if (key === 'admin' && value && typeof value === 'object') {
      lines.push({ label: 'Compte supprimé', value: `${value.first_name} ${value.last_name}` })
      if (value.email) lines.push({ label: 'E-mail', value: value.email })
      if (value.roles) lines.push({ label: 'Rôle', value: formatValue('roles', value.roles) })
    } else {
      lines.push({ label: FIELD_LABELS[key] ?? humanize(key), value: formatValue(key, value) })
    }
  }
  return lines
}