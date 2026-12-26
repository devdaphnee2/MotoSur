import Modal from './Modal'
import { errorMessage } from './apiErrors'
import styles from './admin.module.scss'

export default function ConfirmModal({
  title, message, confirmLabel = 'Confirmer', danger = false,
  pending = false, error = null, onConfirm, onClose,
}) {
  return (
    <Modal title={title} onClose={onClose}>
      <p>{message}</p>
      {error && <p className={styles.error}>{errorMessage(error)}</p>}
      <div className={styles.actions}>
        <button className={styles.secondary} onClick={onClose}>Annuler</button>
        <button className={danger ? styles.danger : styles.button}
          onClick={onConfirm} disabled={pending}>
          {confirmLabel}
        </button>
      </div>
    </Modal>
  )
}