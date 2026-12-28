import { useEffect, useState } from 'react'
import { applicationsService } from './applicationsService'
import styles from './ApplicationDetailPage.module.css'

export default function DocumentViewer({ applicationId, document, onClose }) {
  const [fileUrl, setFileUrl] = useState(null)
  const [error, setError] = useState(false)

  useEffect(() => {
    let url = null
    let cancelled = false

    applicationsService
      .documentBlob(applicationId, document.id)
      .then((blob) => {
        if (cancelled) return
        url = URL.createObjectURL(blob)
        setFileUrl(url)
      })
      .catch(() => !cancelled && setError(true))

    return () => {
      cancelled = true
      if (url) URL.revokeObjectURL(url)
    }
  }, [applicationId, document.id])

  return (
    <div className={styles.viewer}>
      <button type="button" onClick={onClose}>Fermer</button>
      {error && <p role="alert">Impossible d’ouvrir ce document.</p>}
      {!error && !fileUrl && <p>Chargement…</p>}
      {fileUrl && (document.mime_type === 'application/pdf'
        ? <iframe src={fileUrl} title="Document" />
        : <img src={fileUrl} alt="Document du conducteur" />)}
    </div>
  )
}