// Transforme une erreur axios en message lisible
export function errorMessage(error) {
  if (!error.response) return 'Impossible de joindre le serveur.'
  const { errors, message } = error.response.data ?? {}
  const details = errors ? Object.values(errors).flat().join(' ') : ''
  return details || message || 'Une erreur est survenue.'
}