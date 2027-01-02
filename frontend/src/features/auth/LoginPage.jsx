import { useState } from 'react'
import { useNavigate, useLocation } from 'react-router-dom'
import { useAuth } from './AuthContext'
import { login } from './authService'
import styles from './LoginPage.module.scss'

export default function LoginPage() {
  const { signIn } = useAuth()
  const navigate = useNavigate()
  const location = useLocation()
  const from = location.state?.from?.pathname || '/'

  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState('')
  const [loading, setLoading] = useState(false)

  async function handleSubmit(e) {
    e.preventDefault()
    setError('')
    setLoading(true)

    try {
      const res = await login(email, password)
      if (!res.success) {
        setError(res.message || 'Identifiants incorrects.')
        return
      }
      const { token, user } = res.data
      // Refuser les comptes sans rôle admin
      if (!user.roles.includes('admin') && !user.roles.includes('super_admin')) {
        setError("Accès réservé aux administrateurs.")
        return
      }
      signIn(token, user)
      navigate(from, { replace: true })
    } catch (err) {
      const msg = err.response?.data?.message
      setError(msg || "Impossible de joindre le serveur. Vérifiez que l'API est démarrée.")
    } finally {
      setLoading(false)
    }
  }

  return (
    <div className={styles.page}>
      {/* Animation du motard en arrière-plan */}
      <img 
        src="/images/motosur.png" 
        alt="Moto" 
        className={styles.motoRider}
      />
      
      <div className={styles.card}>
        <div className={styles.brand}>
          <img src="/images/motosur.png" alt="MotoSûr" className={styles.brandIcon} />
          <h1 className={styles.brandName}>MotoSûr</h1>
          <p className={styles.brandSub}>Espace administration</p>
        </div>

        <form onSubmit={handleSubmit} className={styles.form}>
          <div className={styles.field}>
            <label htmlFor="email" className={styles.label}>Adresse e-mail</label>
            <input
              id="email"
              type="email"
              className={styles.input}
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              required
              autoComplete="email"
              placeholder="admin@motosur.cm"
            />
          </div>

          <div className={styles.field}>
            <label htmlFor="password" className={styles.label}>Mot de passe</label>
            <input
              id="password"
              type="password"
              className={styles.input}
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              required
              autoComplete="current-password"
              placeholder="••••••••"
            />
          </div>

          {error && <p className={styles.error}>{error}</p>}

          <button type="submit" className={styles.button} disabled={loading}>
            {loading ? 'Connexion...' : 'Se connecter'}
          </button>
        </form>
      </div>
    </div>
  )
}
