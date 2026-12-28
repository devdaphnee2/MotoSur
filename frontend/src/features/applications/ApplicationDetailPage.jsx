import { useState } from 'react'
import { Link, useParams } from 'react-router-dom'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { usePermissions } from '../auth/usePermissions'
import { applicationsService } from './applicationsService'
import StatusBadge from './StatusBadge'
import DocumentViewer from './DocumentViewer'
import RejectModal from './RejectModal'
import styles from './ApplicationDetailPage.module.css'

const DOCUMENT_LABELS = { cni: 'CNI', license: 'Permis de conduire', registration: 'Carte grise' }

export default function ApplicationDetailPage() {
  const { id } = useParams()
  const queryClient = useQueryClient()
  const { hasPermission } = usePermissions()
  const [openedDocument, setOpenedDocument] = useState(null)
  const [rejecting, setRejecting] = useState(false)

  const { data: application, isPending, isError } = useQuery({
    queryKey: ['application', id],
    queryFn: () => applicationsService.show(id),
  })

  const decision = useMutation({
    mutationFn: ({ accept, reason }) =>
      accept ? applicationsService.accept(id) : applicationsService.reject(id, reason),
    onSuccess: () => {
      setRejecting(false)
      queryClient.invalidateQueries({ queryKey: ['application', id] })
      queryClient.invalidateQueries({ queryKey: ['applications'] })
    },
  })

  if (isPending) return <p>Chargement…</p>
  if (isError) return <p role="alert">Candidature introuvable ou inaccessible.</p>

  const canDecide =
    hasPermission('applications.decide') && ['submitted', 'under_review'].includes(application.status)

  function accept() {
    if (window.confirm('Accepter cette candidature ?')) decision.mutate({ accept: true })
  }

  return (
    <section className={styles.page}>
      <Link to="/applications" className={styles.back}>← Retour à la liste</Link>

      <header className={styles.header}>
        <span className={styles.avatar}>
          {application.user?.first_name?.[0]}{application.user?.last_name?.[0]}
        </span>
        <h1>{application.user?.first_name} {application.user?.last_name}</h1>
        <StatusBadge status={application.status} />
      </header>

      <div className={styles.columns}>
        <div className={styles.panel}>
          <h2>Dossier conducteur</h2>
          <dl className={styles.infos}>
            <dt>Téléphone</dt><dd>{application.user?.phone}</dd>
            <dt>Région</dt><dd>{application.user?.region?.name ?? '—'}</dd>
            <dt>Syndicat</dt><dd>{application.syndicat?.name ?? '—'}</dd>
            <dt>Moto</dt>
            <dd>{application.vehicle_brand} {application.vehicle_model} ({application.vehicle_color})</dd>
            <dt>Plaque</dt><dd>{application.vehicle_plate ?? '—'}</dd>
            {application.rejection_reason && (
              <><dt>Motif du rejet</dt><dd>{application.rejection_reason}</dd></>
            )}
          </dl>
        </div>

        <div className={styles.panel}>
          <h2>Documents</h2>
          {application.documents.length === 0 && <p>Aucun document.</p>}
          <ul className={styles.documents}>
            {application.documents.map((document) => (
              <li key={document.id}>
                <span>{DOCUMENT_LABELS[document.type] ?? document.type}</span>
                {hasPermission('applications.view_documents') && (
                  <button type="button" onClick={() => setOpenedDocument(document)}>Voir</button>
                )}
              </li>
            ))}
          </ul>
        </div>
      </div>

      {openedDocument && (
        <DocumentViewer
          key={openedDocument.id}
          applicationId={application.id}
          document={openedDocument}
          onClose={() => setOpenedDocument(null)}
        />
      )}

      {decision.isError && (
        <p role="alert">{decision.error.response?.data?.message ?? 'La décision n’a pas pu être enregistrée.'}</p>
      )}

      {canDecide && (
        <div className={styles.actions}>
          <button type="button" className={styles.accept} disabled={decision.isPending} onClick={accept}>
            Accepter
          </button>
          <button type="button" className={styles.reject} disabled={decision.isPending} onClick={() => setRejecting(true)}>
            Rejeter
          </button>
        </div>
      )}

      {rejecting && (
        <RejectModal
          pending={decision.isPending}
          onCancel={() => setRejecting(false)}
          onConfirm={(reason) => decision.mutate({ accept: false, reason })}
        />
      )}
    </section>
  )
}