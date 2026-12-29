import { useState } from 'react'
import { Link } from 'react-router-dom'
import { useQuery } from '@tanstack/react-query'
import { applicationsService } from './applicationsService'
import { STATUS_LABELS } from './statusLabels'
import StatusBadge from './StatusBadge'
import styles from './ApplicationsListPage.module.css'

export default function ApplicationsListPage() {
  const [status, setStatus] = useState('submitted')
  const [page, setPage] = useState(1)

  const { data, isPending, isError } = useQuery({
    queryKey: ['applications', status, page],
    queryFn: () => applicationsService.list({ status, page }),
  })

  function changeStatus(value) {
    setStatus(value)
    setPage(1)
  }

  const tabs = [['', 'Toutes'], ...Object.entries(STATUS_LABELS)]

  return (
    <section className={styles.page}>
      <header className={styles.header}>
        <h1>Candidatures des conducteurs</h1>
        <Link to="/applications/history">Historique des décisions →</Link>
      </header>

      <div className={styles.card}>
        <div className={styles.tabs}>
          {tabs.map(([value, label]) => (
            <button
              key={value}
              type="button"
              aria-pressed={status === value}
              className={status === value ? styles.activeTab : styles.tab}
              onClick={() => changeStatus(value)}
            >
              {label}
            </button>
          ))}
        </div>

      {isPending && <p>Chargement…</p>}
      {isError && <p role="alert">Impossible de charger les candidatures.</p>}
      {data && data.data.length === 0 && <p>Aucune candidature.</p>}

      {data && data.data.length > 0 && (
        <>
          <div className={styles.tableWrapper}>
            <table className={styles.table}>
              <thead>
                <tr>
                  <th>Conducteur</th>
                  <th>Téléphone</th>
                  <th>Syndicat</th>
                  <th>Plaque</th>
                  <th>Soumise le</th>
                  <th>Statut</th>
                </tr>
              </thead>
              <tbody>
                {data.data.map((application) => (
                  <tr key={application.id}>
                    <td>
                      <Link to={`/applications/${application.id}`}>
                        {application.user?.first_name} {application.user?.last_name}
                      </Link>
                    </td>
                    <td>{application.user?.phone}</td>
                    <td>{application.syndicat?.name ?? '—'}</td>
                    <td>{application.vehicle_plate ?? '—'}</td>
                    <td>
                      {application.submitted_at
                        ? new Date(application.submitted_at).toLocaleDateString('fr-FR')
                        : '—'}
                    </td>
                    <td><StatusBadge status={application.status} /></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>

          <div className={styles.pagination}>
            <button type="button" disabled={page <= 1} onClick={() => setPage(page - 1)}>
              Précédent
            </button>
            <span>Page {data.current_page} sur {data.last_page}</span>
            <button type="button" disabled={page >= data.last_page} onClick={() => setPage(page + 1)}>
              Suivant
            </button>
          </div>
        </>
      )}
      </div>
    </section>
  )
}