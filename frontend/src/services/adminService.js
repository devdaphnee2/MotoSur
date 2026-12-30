import apiClient from './apiClient'
import { mock } from '../features/admin-management/syndicatsMock'

export const USE_MOCK = import.meta.env.DEV && import.meta.env.VITE_MOCK_ADMIN === 'true'

// L'API répond { success, message, data, errors } : on ne garde que data
const unwrap = (promise) => promise.then((response) => response.data.data)

// ---------- Syndicats (T07) : simulation possible ----------
const SYNDICATS = '/api/admin/syndicats'

const syndicatApi = {
  list: () => unwrap(apiClient.get(SYNDICATS)),
  regions: () => unwrap(apiClient.get('/api/regions')),
  create: (values) => unwrap(apiClient.post(SYNDICATS, values)),
  update: (id, values) => unwrap(apiClient.put(`${SYNDICATS}/${id}`, values)),
  remove: (id) => unwrap(apiClient.delete(`${SYNDICATS}/${id}`)),
  // Pas de route de liste des conducteurs pour l'instant : À valider avec M2/M3.
  candidates: null,
  setPresident: (id, userId) =>
    unwrap(apiClient.put(`${SYNDICATS}/${id}/president`, { user_id: userId })),
}

export const syndicatService = USE_MOCK ? mock : syndicatApi

// ---------- Administrateurs (T08) : toujours le vrai serveur ----------
const ADMINS = '/api/admin/admins'

export const adminService = {
  list: () => unwrap(apiClient.get(ADMINS)),
  create: (values) => unwrap(apiClient.post(ADMINS, values)),
  update: (id, values) => unwrap(apiClient.put(`${ADMINS}/${id}`, values)),
  setStatus: (id, status) => unwrap(apiClient.patch(`${ADMINS}/${id}/status`, { status })),
  remove: (id) => unwrap(apiClient.delete(`${ADMINS}/${id}`)),
}

// ---------- Rôles et permissions (T08) ----------
const ADMIN = '/api/admin'

export const rolesService = {
  roles: () => unwrap(apiClient.get(`${ADMIN}/roles`)),
  permissions: () => unwrap(apiClient.get(`${ADMIN}/permissions`)),
  updatePermissions: (roleId, permissions) =>
    unwrap(apiClient.put(`${ADMIN}/roles/${roleId}/permissions`, { permissions })),
}

// ---------- Journal d'audit (T08) ----------
export const auditService = {
  // Réponse paginée : { data: [...], current_page, last_page, total }
  list: (params) => unwrap(apiClient.get(`${ADMIN}/audit-logs`, { params })),
}