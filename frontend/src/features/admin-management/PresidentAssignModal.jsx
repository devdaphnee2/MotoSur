import { useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import Modal from '../../components/common/Modal'
import { errorMessage } from '../../components/common/apiErrors'
import { syndicatService } from '../../services/adminService'
import styles from '../../components/common/admin.module.scss'

export default function PresidentAssignModal({ syndicat, onClose }) {
  const queryClient = useQueryClient()
  const [userId, setUserId] = useState(syndicat.president?.id ?? '')

  const candidates = useQuery({
    queryKey: ['president-candidates', syndicat.id],
    queryFn: () => syndicatService.candidates(syndicat.id),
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

  return (
    <Modal title={`Président : ${syndicat.name}`} onClose={onClose}>
      <form onSubmit={(e) => { e.preventDefault(); save.mutate() }}>
        <label className={styles.field}>
          Conducteur
          <select value={userId} onChange={(e) => setUserId(e.target.value)}
            disabled={!candidates.data}>
            <option value="">Aucun président</option>
            {candidates.data?.map((d) => (
              <option key={d.id} value={d.id}>
                {d.first_name} {d.last_name} ({d.phone})
              </option>
            ))}
          </select>
        </label>
        {error && <p className={styles.error}>{errorMessage(error)}</p>}
        <div className={styles.actions}>
          <button type="button" className={styles.secondary} onClick={onClose}>Annuler</button>
          <button className={styles.button} disabled={!candidates.data || save.isPending}>
            Enregistrer
          </button>
        </div>
      </form>
    </Modal>
  )
}