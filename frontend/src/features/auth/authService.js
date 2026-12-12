import apiClient from '../../services/apiClient'

export async function login(email, password) {
  const response = await apiClient.post('/api/auth/login', { email, password })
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
