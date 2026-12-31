import { useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import Modal from '../../components/common/Modal'
import PageHeader from '../../components/common/PageHeader'
import Icon from '../../components/common/Icon'
import { errorMessage } from '../../components/common/apiErrors'
import PermissionGate from '../auth/PermissionGate'
import { syndicatService, USE_MOCK } from '../../services/adminService'
import PresidentAssignModal from './PresidentAssignModal'
import styles from '../../components/common/admin.module.scss'

function SyndicatFormModal({ syndicat, onClose }) {
  const queryClient = useQueryClient()
  const [name, setName] = useState(syndicat.name ?? '')
  const [regionId, setRegionId] = useState(syndicat.region_id ?? '')
  const regions = useQuery({ queryKey: ['regions'], queryFn: syndicatService.regions })

  const save = useMutation({
    mutationFn: () => {
      const values = { name: name.trim(), region_id: Number(regionId) }
      return syndicat.id
        ? syndicatService.update(syndicat.id, values)
        : syndicatService.create(values)
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['syndicats'] })
      onClose()
    },
  })

  const error = regions.error || save.error

  return (
    <Modal title={syndicat.id ? 'Modifier le syndicat' : 'Nouveau syndicat'} onClose={onClose}>
      <form onSubmit={(e) => { e.preventDefault(); save.mutate() }}>
        <label className={styles.field}>
          Nom
          <input value={name} onChange={(e) => setName(e.target.value)} required />
        </label>
        <label className={styles.field}>
          Région
          <select value={regionId} onChange={(e) => setRegionId(e.target.value)} required>
            <option value="">Choisir une région</option>
            {regions.data?.map((r) => <option key={r.id} value={r.id}>{r.name}</option>)}
          </select>
        </label>
        {error && <p className={styles.error}>{errorMessage(error)}</p>}
        <div className={styles.actions}>
          <button type="button" className={styles.secondary} onClick={onClose}>Annuler</button>
          <button className={styles.button} disabled={save.isPending}>Enregistrer</button>
        </div>
      </form>
    </Modal>
  )
}

function DeleteModal({ syndicat, onClose }) {
  const queryClient = useQueryClient()
  const remove = useMutation({
    mutationFn: () => syndicatService.remove(syndicat.id),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['syndicats'] })
      onClose()
    },
  })

  return (
    <Modal title="Supprimer le syndicat" onClose={onClose}>
      <p>Supprimer « {syndicat.name} » ?</p>
      {remove.error && <p className={styles.error}>{errorMessage(remove.error)}</p>}
      <div className={styles.actions}>
        <button className={styles.secondary} onClick={onClose}>Annuler</button>
        <button className={styles.danger} onClick={() => remove.mutate()}
          disabled={remove.isPending}>Supprimer</button>
      </div>
    </Modal>
  )
}

export default function SyndicatsPage() {
  // modal = { type: 'form' | 'president' | 'delete', syndicat }
  const [modal, setModal] = useState(null)
  const close = () => setModal(null)
  const { data, error, isPending } = useQuery({
    queryKey: ['syndicats'],
    queryFn: syndicatService.list,
  })

  return (
    <section>
      <PageHeader title="Gestion des syndicats"
        subtitle="Un syndicat par région, avec son président.">
        <PermissionGate permission="syndicats.manage">
          <button className={styles.accent}
            onClick={() => setModal({ type: 'form', syndicat: {} })}>
            <Icon name="plus" /> Ajouter un syndicat
          </button>
        </PermissionGate>
      </PageHeader>

      {USE_MOCK && <p className={styles.notice}>Simulation : ces données sont fictives.</p>}

      {isPending && <p className={styles.empty}>Chargement…</p>}
      {error && <p className={styles.error}>{errorMessage(error)}</p>}
      {data?.length === 0 && <p className={styles.empty}>Aucun syndicat pour le moment.</p>}

      {data?.length > 0 && (
        <div className={styles.card}>
          <table className={styles.table}>
            <thead>
              <tr><th>N°</th><th>Syndicat</th><th>Région</th><th>Président</th><th></th></tr>
            </thead>
            <tbody>
              {data.map((s, index) => (
                <tr key={s.id}>
                  <td data-label="N°">{index + 1}</td>
                  <td data-label="Syndicat">{s.name}</td>
                  <td data-label="Région">{s.region?.name}</td>
                  <td data-label="Président">
                    {s.president
                      ? `${s.president.first_name} ${s.president.last_name}`
                      : 'Non désigné'}
                  </td>
                  <td>
                    <PermissionGate permission="syndicats.manage">
                      <div className={styles.actions}>
                        <button className={`${styles.actionBtn} ${styles.actionEdit}`}
                          onClick={() => setModal({ type: 'president', syndicat: s })}>
                          <Icon name="user" /> Nommer le président
                        </button>
                        <button className={`${styles.actionBtn} ${styles.actionEdit}`}
                          onClick={() => setModal({ type: 'form', syndicat: s })}>
                          <Icon name="edit" /> Modifier
                        </button>
                        <button className={`${styles.actionBtn} ${styles.actionRemove}`}
                          onClick={() => setModal({ type: 'delete', syndicat: s })}>
                          <Icon name="trash" /> Supprimer
                        </button>
                      </div>
                    </PermissionGate>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {modal?.type === 'form' && <SyndicatFormModal syndicat={modal.syndicat} onClose={close} />}
      {modal?.type === 'president' && <PresidentAssignModal syndicat={modal.syndicat} onClose={close} />}
      {modal?.type === 'delete' && <DeleteModal syndicat={modal.syndicat} onClose={close} />}
    </section>
  )
}