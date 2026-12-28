import { useState } from 'react'
import styles from './ApplicationDetailPage.module.css'

export default function RejectModal({ pending, onConfirm, onCancel }) {
  const [reason, setReason] = useState('')
  const tooShort = reason.trim().length < 10

  return (
    <div className={styles.overlay}>
      <div className={styles.modal} role="dialog" aria-modal="true" aria-label="Rejeter la candidature">
        <h2>Rejeter la candidature</h2>
        <label>
          Motif (10 caractères minimum)
          <textarea rows={4} maxLength={1000} value={reason} onChange={(e) => setReason(e.target.value)} />
        </label>
        <div className={styles.actions}>
          <button type="button" onClick={onCancel}>Annuler</button>
          <button type="button" className={styles.reject} disabled={tooShort || pending} onClick={() => onConfirm(reason.trim())}>
            Confirmer le rejet
          </button>
        </div>
      </div>
    </div>
  )
}