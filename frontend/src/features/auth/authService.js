import apiClient from '../../services/apiClient'

export async function login(email, password) {
  // Le backend attend le champ "login" (téléphone ou e-mail)
  const response = await apiClient.post('/api/auth/login', { login: email, password })
  return response.data
}

export async function logout() {
  const response = await apiClient.post('/api/auth/logout')
  return response.data
}

export async function getMe() {
  const response = await apiClient.get('/api/me')
  return response.data
}
