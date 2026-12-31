import { useState } from 'react'
import { keepPreviousData, useQuery } from '@tanstack/react-query'
import PageHeader from '../../components/common/PageHeader'
import { errorMessage } from '../../components/common/apiErrors'
import { adminService, auditService, rolesService } from '../../services/adminService'
import { ACTION_LABELS, ROLE_LABELS, actionLabel, detailLines } from '../admin-management/labels'
import styles from '../../components/common/admin.module.scss'

const EMPTY = { action: '', from: '', to: '' }

// Date au format aaaa-mm-jj (heure locale), « offset » jours en arrière
const isoDay = (offset = 0) => {
  const d = new Date()
  d.setDate(d.getDate() - offset)
  return d.toLocaleDateString('sv-SE')
}

const PERIODS = [
  { id: 'all', label: 'Tout', range: () => ({ from: '', to: '' }) },
  { id: 'today', label: "Aujourd'hui", range: () => ({ from: isoDay(0), to: isoDay(0) }) },
  { id: '7', label: '7 jours', range: () => ({ from: isoDay(6), to: isoDay(0) }) },
  { id: '30', label: '30 jours', range: () => ({ from: isoDay(29), to: isoDay(0) }) },
]

export default function AuditLogsPage() {
  const [form, setForm] = useState(EMPTY)       // ce que l'utilisateur tape
  const [filters, setFilters] = useState(EMPTY) // ce qui est appliqué
  const [page, setPage] = useState(1)

  const { data, error, isPending } = useQuery({
    queryKey: ['audit-logs', filters, page],
    queryFn: () => {
      // On n'envoie que les filtres remplis
      const params = Object.fromEntries(Object.entries(filters).filter(([, v]) => v))
      return auditService.list({ ...params, page })
    },
    placeholderData: keepPreviousData,
  })

  // Pour afficher « Compte de Marie Ngono » au lieu d'un numéro.
  // Si ces listes ne sont pas disponibles, on retombe sur le numéro.
  const admins = useQuery({ queryKey: ['admins'], queryFn: adminService.list, retry: false })
  const roles = useQuery({ queryKey: ['roles'], queryFn: rolesService.roles, retry: false })

  function subjectLabel(log) {
    const type = log.subject_type?.split('\\').pop()
    const id = log.subject_id

    if (log.action === 'admin.deleted' && log.details?.admin) {
      return `Compte de ${log.details.admin.first_name} ${log.details.admin.last_name}`
    }
    if (type === 'User') {
      const admin = admins.data?.find((a) => a.id === id)
      return admin ? `Compte de ${admin.first_name} ${admin.last_name}` : `Compte n°${id}`
    }
    if (type === 'Role') {
      const role = roles.data?.find((r) => r.id === id)
      return role ? `Rôle « ${ROLE_LABELS[role.name] ?? role.name} »` : `Rôle n°${id}`
    }
    return type ? `${type} n°${id}` : '—'
  }

  const set = (field) => (e) => setForm({ ...form, [field]: e.target.value })

  const activePeriod = PERIODS.find((p) => {
    const r = p.range()
    return r.from === filters.from && r.to === filters.to
  })?.id

  function pickPeriod(period) {
    const range = period.range()
    setForm({ ...form, ...range })
    setFilters({ ...filters, ...range })
    setPage(1)
  }

  function apply(e) {
    e.preventDefault()
    setPage(1)
    setFilters(form)
  }

  function reset() {
    setForm(EMPTY)
    setFilters(EMPTY)
    setPage(1)
  }

  const logs = data?.data ?? []

  return (
    <section>
      <PageHeader title="Journal d'audit"
        subtitle="L'historique des actions sensibles faites par les administrateurs." />

      <div className={styles.tabs}>
        {PERIODS.map((p) => (
          <button key={p.id} type="button"
            className={`${styles.tab} ${activePeriod === p.id ? styles.tabActive : ''}`}
            onClick={() => pickPeriod(p)}>
            {p.label}
          </button>
        ))}
      </div>

      <form className={styles.filters} onSubmit={apply}>
        <label className={styles.field}>
          Action
          <select value={form.action} onChange={set('action')}>
            <option value="">Toutes</option>
            {Object.entries(ACTION_LABELS).map(([value, label]) => (
              <option key={value} value={value}>{label}</option>
            ))}
          </select>
        </label>
        <label className={styles.field}>
          Du
          <input type="date" value={form.from} onChange={set('from')} />
        </label>
        <label className={styles.field}>
          Au
          <input type="date" value={form.to} onChange={set('to')} />
        </label>
        <div className={styles.actions}>
          <button className={styles.button}>Filtrer</button>
          <button type="button" className={styles.secondary} onClick={reset}>Réinitialiser</button>
        </div>
      </form>

      {isPending && <p className={styles.empty}>Chargement…</p>}
      {error && <p className={styles.error}>{errorMessage(error)}</p>}
      {data && logs.length === 0 && <p className={styles.empty}>Aucune entrée pour ces filtres.</p>}

      {logs.length > 0 && (
        <>
          <div className={styles.card}>
            <table className={styles.table}>
              <thead>
                <tr>
                  <th>Date</th><th>Qui</th><th>Action</th>
                  <th>Concerne</th><th>Adresse IP</th><th>Détail</th>
                </tr>
              </thead>
              <tbody>
                {logs.map((log) => {
                  const lines = detailLines(log.details)
                  return (
                    <tr key={log.id}>
                      <td data-label="Date">{new Date(log.created_at).toLocaleString('fr-FR')}</td>
                      <td data-label="Qui">
                        {log.user ? `${log.user.first_name} ${log.user.last_name}` : 'Système'}
                      </td>
                      <td data-label="Action">{actionLabel(log.action)}</td>
                      <td data-label="Concerne">{subjectLabel(log)}</td>
                      <td data-label="Adresse IP">{log.ip_address ?? '—'}</td>
                      <td data-label="Détail">
                        {lines.length === 0 ? '—' : (
                          <details>
                            <summary>Voir le détail</summary>
                            <ul className={styles.detailList}>
                              {lines.map((line) => (
                                <li key={line.label}>
                                  <strong>{line.label} :</strong>{' '}
                                  {line.items ? (
                                    <ul>{line.items.map((item) => <li key={item}>{item}</li>)}</ul>
                                  ) : line.value}
                                </li>
                              ))}
                            </ul>
                          </details>
                        )}
                      </td>
                    </tr>
                  )
                })}
              </tbody>
            </table>
          </div>

          <div className={styles.pager}>
            <button className={styles.secondary} disabled={page <= 1}
              onClick={() => setPage(page - 1)}>Précédent</button>
            <span>Page {data.current_page} sur {data.last_page} ({data.total} entrées)</span>
            <button className={styles.secondary} disabled={page >= data.last_page}
              onClick={() => setPage(page + 1)}>Suivant</button>
          </div>
        </>
      )}
    </section>
  )
}