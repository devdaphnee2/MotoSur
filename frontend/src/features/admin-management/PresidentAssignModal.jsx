import { useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import Modal from '../../components/common/Modal'
import { errorMessage } from '../../components/common/apiErrors'
import { syndicatService } from '../../services/adminService'
import styles from '../../components/common/admin.module.scss'

export default function PresidentAssignModal({ syndicat, onClose }) {
  const queryClient = useQueryClient()
  const [userId, setUserId] = useState(syndicat.president?.id ?? '')

  // Liste de conducteurs : seulement en simulation. Avec le vrai serveur,
  // on saisit l'identifiant du conducteur (aucune route de liste pour l'instant).
  const hasList = typeof syndicatService.candidates === 'function'

  const candidates = useQuery({
    queryKey: ['president-candidates', syndicat.id],
    queryFn: () => syndicatService.candidates(syndicat.id),
    enabled: hasList,
  })

  const save = useMutation({
    mutationFn: () =>
      syndicatService.setPresident(syndicat.id, userId === '' ? null : Number(userId)),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['syndicats'] })
      onClose()
    },
  })

  const error = candidates.error || save.error
  const ready = !hasList || Boolean(candidates.data)
  const removing = userId === '' && Boolean(syndicat.president)

  return (
    <Modal title="Nomination d'un président" onClose={onClose}>
      <div className={styles.infoLine}>
        <span>Région</span><strong>{syndicat.region?.name}</strong>
      </div>
      <div className={styles.infoLine}>
        <span>Syndicat</span><strong>{syndicat.name}</strong>
      </div>

      <form onSubmit={(e) => { e.preventDefault(); save.mutate() }}>
        {hasList ? (
          <label className={styles.field}>
            Président
            <select value={userId} onChange={(e) => setUserId(e.target.value)} disabled={!ready}>
              <option value="">Aucun président</option>
              {candidates.data?.map((d) => (
                <option key={d.id} value={d.id}>
                  {d.first_name} {d.last_name} ({d.phone})
                </option>
              ))}
            </select>
          </label>
        ) : (
          <label className={styles.field}>
            Identifiant du conducteur (laisser vide pour retirer le président)
            <input type="number" min="1" value={userId}
              onChange={(e) => setUserId(e.target.value)} />
          </label>
        )}
        {error && <p className={styles.error}>{errorMessage(error)}</p>}
        <div className={styles.actions}>
          <button type="button" className={styles.secondary} onClick={onClose}>Annuler</button>
          <button className={removing ? styles.danger : styles.button}
            disabled={!ready || save.isPending}>
            {removing ? 'Retirer le président' : 'Nommer'}
          </button>
        </div>
      </form>
    </Modal>
  )
}