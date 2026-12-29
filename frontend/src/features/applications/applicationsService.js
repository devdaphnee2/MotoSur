import apiClient from '../../services/apiClient'

const BASE = '/api/admin/applications'

// L'API répond { success, message, data, errors } : on ne garde que data
const data = (response) => response.data.data

export const applicationsService = {
  list: ({ status, page }) =>
    apiClient.get(BASE, { params: { status: status || undefined, page } }).then(data),

  history: (page) => apiClient.get(`${BASE}/history`, { params: { page } }).then(data),

  show: (id) => apiClient.get(`${BASE}/${id}`).then(data),

  // Le lien signé exige aussi le jeton : on télécharge le fichier avec apiClient
  async documentBlob(applicationId, documentId) {
    const { url } = await apiClient
      .get(`${BASE}/${applicationId}/documents/${documentId}/url`)
      .then(data)
    const response = await apiClient.get(url, { responseType: 'blob' })
    return response.data
  },

  accept: (id) => apiClient.post(`${BASE}/${id}/accept`).then(data),

  reject: (id, reason) => apiClient.post(`${BASE}/${id}/reject`, { reason }).then(data),
}