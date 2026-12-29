import { useState } from 'react'
import { Link } from 'react-router-dom'
import { useQuery } from '@tanstack/react-query'
import { applicationsService } from './applicationsService'
import StatusBadge from './StatusBadge'
import styles from './ApplicationsListPage.module.css'

export default function ApplicationHistoryPage() {
  const [page, setPage] = useState(1)

  const { data, isPending, isError } = useQuery({
    queryKey: ['applications', 'history', page],
    queryFn: () => applicationsService.history(page),
  })

  return (
    <section className={styles.page}>
      <header className={styles.header}>
        <h1>Historique des décisions</h1>
        <Link to="/applications">← Retour aux candidatures</Link>
      </header>

      <div className={styles.card}>
        {isPending && <p>Chargement…</p>}
        {isError && <p role="alert">Impossible de charger l’historique.</p>}
        {data && data.data.length === 0 && <p>Aucune décision.</p>}

        {data && data.data.length > 0 && (
          <>
            <div className={styles.tableWrapper}>
              <table className={styles.table}>
                <thead>
                  <tr>
                    <th>Conducteur</th>
                    <th>Décision</th>
                    <th>Décidée par</th>
                    <th>Date</th>
                    <th>Motif</th>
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
                      <td><StatusBadge status={application.status} /></td>
                      <td>
                        {application.decided_by
                          ? `${application.decided_by.first_name} ${application.decided_by.last_name}`
                          : '—'}
                      </td>
                      <td>
                        {application.decided_at
                          ? new Date(application.decided_at).toLocaleString('fr-FR')
                          : '—'}
                      </td>
                      <td>{application.rejection_reason ?? '—'}</td>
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