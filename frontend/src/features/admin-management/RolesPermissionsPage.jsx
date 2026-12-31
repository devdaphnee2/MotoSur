import { useEffect, useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import PageHeader from '../../components/common/PageHeader'
import { errorMessage } from '../../components/common/apiErrors'
import { rolesService } from '../../services/adminService'
import { ROLE_LABELS, moduleLabel, permissionLabel } from './labels'
import styles from '../../components/common/admin.module.scss'

// ['a.view', 'a.edit', 'b.view'] devient [['a', [...]], ['b', [...]]]
function groupByModule(permissions) {
  const groups = {}
  permissions.forEach((p) => {
    const module = p.split('.')[0]
    ;(groups[module] ??= []).push(p)
  })
  return Object.entries(groups)
}

export default function RolesPermissionsPage() {
  const queryClient = useQueryClient()
  const roles = useQuery({ queryKey: ['roles'], queryFn: rolesService.roles })
  const permissions = useQuery({ queryKey: ['permissions'], queryFn: rolesService.permissions })

  const adminRole = roles.data?.find((r) => r.name === 'admin')
  const superRole = roles.data?.find((r) => r.name === 'super_admin')

  const [current, setCurrent] = useState('admin') // rôle affiché
  const [selected, setSelected] = useState(new Set()) // droits cochés du rôle admin
  const [saved, setSaved] = useState(false)

  // Remplit les cases dès que le rôle admin est chargé
  useEffect(() => {
    if (adminRole) setSelected(new Set(adminRole.permissions))
  }, [adminRole])

  const save = useMutation({
    mutationFn: () => rolesService.updatePermissions(adminRole.id, [...selected]),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['roles'] })
      setSaved(true)
    },
  })

  function toggle(permission) {
    const next = new Set(selected)
    next.has(permission) ? next.delete(permission) : next.add(permission)
    setSelected(next)
    setSaved(false)
  }

  const error = roles.error || permissions.error || save.error
  const ready = adminRole && superRole && permissions.data
  const readOnly = current === 'super_admin'
  const isChecked = (p) => (readOnly ? superRole.permissions.includes(p) : selected.has(p))

  return (
    <section>
      <PageHeader title="Rôles et permissions"
        subtitle="Choisissez ce que chaque type de compte a le droit de faire.">
        {!readOnly && (
          <button className={styles.accent} onClick={() => save.mutate()}
            disabled={!ready || save.isPending}>
            Enregistrer
          </button>
        )}
      </PageHeader>

      {!ready && !error && <p className={styles.empty}>Chargement…</p>}
      {error && <p className={styles.error}>{errorMessage(error)}</p>}
      {saved && <p className={styles.success}>Les droits ont été enregistrés.</p>}

      {ready && (
        <div className={styles.roleLayout}>
          <div className={styles.roleList}>
            <button
              className={`${styles.roleItem} ${current === 'admin' ? styles.roleItemActive : ''}`}
              onClick={() => setCurrent('admin')}>
              <strong>{ROLE_LABELS.admin}</strong>
              <small>{selected.size} droits accordés</small>
            </button>
            <button
              className={`${styles.roleItem} ${current === 'super_admin' ? styles.roleItemActive : ''}`}
              onClick={() => setCurrent('super_admin')}>
              <strong>{ROLE_LABELS.super_admin}</strong>
              <small>Accès complet (non modifiable)</small>
            </button>
          </div>

          <div className={styles.permPanel}>
            <p className={styles.notice} style={{ marginTop: 16 }}>
              {readOnly
                ? 'Les droits du super administrateur ne peuvent pas être modifiés.'
                : "Ces droits s'appliquent à tous les administrateurs, dès leur prochaine connexion."}
            </p>
            {groupByModule(permissions.data).map(([module, items]) => (
              <div key={module} className={styles.permGroup}>
                <h3>{moduleLabel(module)}</h3>
                {items.map((p) => (
                  <label key={p} className={styles.permItem}>
                    <input type="checkbox" checked={isChecked(p)} disabled={readOnly}
                      onChange={() => toggle(p)} />
                    <span>{permissionLabel(p)}</span>
                  </label>
                ))}
              </div>
            ))}
          </div>
        </div>
      )}
    </section>
  )
}