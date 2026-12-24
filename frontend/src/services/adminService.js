import apiClient from './apiClient'
import { mock } from '../features/admin-management/syndicatsMock'

export const USE_MOCK = import.meta.env.DEV && import.meta.env.VITE_MOCK_ADMIN === 'true'

// L'API répond { success, message, data, errors } : on ne garde que data
const unwrap = (promise) => promise.then((response) => response.data.data)
const BASE = '/api/admin/syndicats'

const api = {
  list: () => unwrap(apiClient.get(BASE)),
  regions: () => unwrap(apiClient.get('/api/regions')),
  create: (values) => unwrap(apiClient.post(BASE, values)),
  update: (id, values) => unwrap(apiClient.put(`${BASE}/${id}`, values)),
  remove: (id) => unwrap(apiClient.delete(`${BASE}/${id}`)),
  // À valider avec M2 : cette route n'est pas prévue dans le plan
  candidates: (id) => unwrap(apiClient.get(`${BASE}/${id}/president-candidates`)),
  setPresident: (id, userId) =>
    unwrap(apiClient.put(`${BASE}/${id}/president`, { user_id: userId })),
}

export const syndicatService = USE_MOCK ? mock : api