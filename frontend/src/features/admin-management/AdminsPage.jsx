import { useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import Modal from '../../components/common/Modal'
import ConfirmModal from '../../components/common/ConfirmModal'
import { errorMessage } from '../../components/common/apiErrors'
import { adminService } from '../../services/adminService'
import { useAuth } from '../auth/AuthContext'
import styles from '../../components/common/admin.module.scss'
import { ROLE_LABELS, STATUS_LABELS } from './labels'
import PageHeader from '../../components/common/PageHeader'
import Icon from '../../components/common/Icon'

// const ROLE_LABELS = { admin: 'Administrateur', super_admin: 'Super administrateur' }
// const STATUS_LABELS = { active: 'Actif', suspended: 'Suspendu', pending: 'En attente' }

// 690000000 devient +237690000000 (le serveur compare le numéro tel qu'envoyé)
function normalizePhone(phone) {
  const digits = phone.replace(/\s+/g, '')
  return /^6\d{8}$/.test(digits) ? `+237${digits}` : digits
}

function AdminFormModal({ admin, onClose }) {
  const queryClient = useQueryClient()
  const isEdit = Boolean(admin.id)
  const [values, setValues] = useState({
    first_name: admin.first_name ?? '',
    last_name: admin.last_name ?? '',
    phone: admin.phone ?? '',
    email: admin.email ?? '',
    role: admin.roles?.includes('super_admin') ? 'super_admin' : 'admin',
    password: '',
    password_confirmation: '',
  })
  const [localError, setLocalError] = useState('')
  const set = (field) => (e) => setValues({ ...values, [field]: e.target.value })

  const save = useMutation({
    mutationFn: () => {
      const payload = {
        first_name: values.first_name.trim(),
        last_name: values.last_name.trim(),
        phone: normalizePhone(values.phone),
        email: values.email.trim(),
        roles: [values.role],
      }
      // À la modification, le mot de passe est facultatif
      if (!isEdit || values.password) {
        payload.password = values.password
        payload.password_confirmation = values.password_confirmation
      }
      return isEdit ? adminService.update(admin.id, payload) : adminService.create(payload)
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admins'] })
      onClose()
    },
  })

  function submit(e) {
    e.preventDefault()
    if (values.password !== values.password_confirmation) {
      setLocalError('Les deux mots de passe sont différents.')
      return
    }
    setLocalError('')
    save.mutate()
  }

  return (
    <Modal title={isEdit ? "Modifier l'administrateur" : 'Nouvel administrateur'} onClose={onClose}>
      <form onSubmit={submit}>
        <label className={styles.field}>
          Prénom
          <input value={values.first_name} onChange={set('first_name')} required />
        </label>
        <label className={styles.field}>
          Nom
          <input value={values.last_name} onChange={set('last_name')} required />
        </label>
        <label className={styles.field}>
          E-mail
          <input type="email" value={values.email} onChange={set('email')} required />
        </label>
        <label className={styles.field}>
          Téléphone
          <input value={values.phone} onChange={set('phone')} placeholder="+237 6XX XXX XXX" required />
        </label>
        <label className={styles.field}>
          Rôle
          <select value={values.role} onChange={set('role')}>
            <option value="admin">{ROLE_LABELS.admin}</option>
            <option value="super_admin">{ROLE_LABELS.super_admin}</option>
          </select>
        </label>
        <label className={styles.field}>
          {isEdit ? 'Nouveau mot de passe (facultatif)' : 'Mot de passe'}
          <input type="password" value={values.password} onChange={set('password')}
            minLength={8} required={!isEdit} autoComplete="new-password" />
        </label>
        <label className={styles.field}>
          Confirmer le mot de passe
          <input type="password" value={values.password_confirmation}
            onChange={set('password_confirmation')} required={!isEdit || Boolean(values.password)}
            autoComplete="new-password" />
        </label>
        {(localError || save.error) && (
          <p className={styles.error}>{localError || errorMessage(save.error)}</p>
        )}
        <div className={styles.actions}>
          <button type="button" className={styles.secondary} onClick={onClose}>Annuler</button>
          <button className={styles.button} disabled={save.isPending}>Enregistrer</button>
        </div>
      </form>
    </Modal>
  )
}

function StatusModal({ admin, onClose }) {
  const queryClient = useQueryClient()
  const next = admin.status === 'active' ? 'suspended' : 'active'
  const change = useMutation({
    mutationFn: () => adminService.setStatus(admin.id, next),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admins'] })
      onClose()
    },
  })
  const suspend = next === 'suspended'
  return (
    <ConfirmModal
      title={suspend ? 'Suspendre le compte' : 'Réactiver le compte'}
      message={`${suspend ? 'Suspendre' : 'Réactiver'} le compte de ${admin.first_name} ${admin.last_name} ?`}
      confirmLabel={suspend ? 'Suspendre' : 'Réactiver'}
      danger={suspend}
      pending={change.isPending}
      error={change.error}
      onConfirm={() => change.mutate()}
      onClose={onClose}
    />
  )
}

function DeleteAdminModal({ admin, onClose }) {
  const queryClient = useQueryClient()
  const remove = useMutation({
    mutationFn: () => adminService.remove(admin.id),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admins'] })
      onClose()
    },
  })
  return (
    <ConfirmModal
      title="Supprimer le compte"
      message={`Supprimer définitivement le compte de ${admin.first_name} ${admin.last_name} ?`}
      confirmLabel="Supprimer"
      danger
      pending={remove.isPending}
      error={remove.error}
      onConfirm={() => remove.mutate()}
      onClose={onClose}
    />
  )
}

const STATUS_CLASS = {
  active: styles.badgeOk,
  suspended: styles.badgeWarn,
}

export default function AdminsPage() {
  const { user: me } = useAuth()
  // modal = { type: 'form' | 'status' | 'delete', admin }
  const [modal, setModal] = useState(null)
  const [search, setSearch] = useState('')
  const close = () => setModal(null)
  const { data, error, isPending } = useQuery({
    queryKey: ['admins'],
    queryFn: adminService.list,
  })

  const term = search.trim().toLowerCase()
  const admins = (data ?? []).filter((a) =>
    `${a.first_name} ${a.last_name} ${a.email ?? ''} ${a.phone ?? ''}`.toLowerCase().includes(term),
  )

  return (
    <section>
      <PageHeader title="Gestion des administrateurs"
        subtitle="Créez les comptes de l'équipe et suspendez-les si besoin.">
        <button className={styles.accent} onClick={() => setModal({ type: 'form', admin: {} })}>
          <Icon name="plus" /> Nouvel administrateur
        </button>
      </PageHeader>

      <div className={styles.searchBar}>
        <Icon name="search" />
        <input value={search} onChange={(e) => setSearch(e.target.value)}
          placeholder="Rechercher un administrateur…" aria-label="Rechercher un administrateur" />
      </div>

      {isPending && <p className={styles.empty}>Chargement…</p>}
      {error && <p className={styles.error}>{errorMessage(error)}</p>}
      {data && admins.length === 0 && <p className={styles.empty}>Aucun administrateur trouvé.</p>}

      {admins.length > 0 && (
        <div className={styles.card}>
          <table className={styles.table}>
            <thead>
              <tr><th>Nom</th><th>E-mail</th><th>Rôle</th><th>Statut</th><th></th></tr>
            </thead>
            <tbody>
              {admins.map((a) => {
                const isMe = a.id === me?.id
                return (
                  <tr key={a.id}>
                    <td data-label="Nom">{a.first_name} {a.last_name}</td>
                    <td data-label="E-mail">{a.email}</td>
                    <td data-label="Rôle">{a.roles.map((r) => ROLE_LABELS[r] ?? r).join(', ')}</td>
                    <td data-label="Statut">
                      <span className={`${styles.badge} ${STATUS_CLASS[a.status] ?? styles.badgeOff}`}>
                        {STATUS_LABELS[a.status] ?? a.status}
                      </span>
                    </td>
                    <td>
                      <div className={styles.actions}>
                        <button className={`${styles.actionBtn} ${styles.actionEdit}`}
                          onClick={() => setModal({ type: 'form', admin: a })}>
                          <Icon name="edit" /> Modifier
                        </button>
                        {!isMe && (
                          <>
                            <button className={`${styles.actionBtn} ${styles.actionWarn}`}
                              onClick={() => setModal({ type: 'status', admin: a })}>
                              <Icon name={a.status === 'active' ? 'ban' : 'check'} />
                              {a.status === 'active' ? ' Suspendre' : ' Réactiver'}
                            </button>
                            <button className={`${styles.actionBtn} ${styles.actionRemove}`}
                              onClick={() => setModal({ type: 'delete', admin: a })}>
                              <Icon name="trash" /> Supprimer
                            </button>
                          </>
                        )}
                      </div>
                    </td>
                  </tr>
                )
              })}
            </tbody>
          </table>
        </div>
      )}

      {modal?.type === 'form' && <AdminFormModal admin={modal.admin} onClose={close} />}
      {modal?.type === 'status' && <StatusModal admin={modal.admin} onClose={close} />}
      {modal?.type === 'delete' && <DeleteAdminModal admin={modal.admin} onClose={close} />}
    </section>
  )
}