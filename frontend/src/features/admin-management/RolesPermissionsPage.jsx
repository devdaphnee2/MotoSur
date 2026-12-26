import { useEffect, useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { errorMessage } from '../../components/common/apiErrors'
import { rolesService } from '../../services/adminService'
import { moduleLabel, permissionLabel } from './labels'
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

  const [selected, setSelected] = useState(new Set())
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

  return (
    <section>
      <div className={styles.toolbar}>
        <h2>Rôles et permissions</h2>
        <button className={styles.button} onClick={() => save.mutate()}
          disabled={!ready || save.isPending}>
          Enregistrer
        </button>
      </div>

      <p className={styles.notice}>
        Cochez ce que les administrateurs ont le droit de faire. Ces droits s'appliquent
        à tous les administrateurs, dès leur prochaine connexion. Les droits du
        super administrateur ne peuvent pas être modifiés.
      </p>

      {!ready && !error && <p>Chargement…</p>}
      {error && <p className={styles.error}>{errorMessage(error)}</p>}
      {saved && <p className={styles.success}>Les droits ont été enregistrés.</p>}

      {ready && (
        <div className={styles.card}>
          <table className={styles.table}>
            <thead>
              <tr>
                <th>Ce que la personne peut faire</th>
                <th>Administrateur</th>
                <th>Super administrateur</th>
              </tr>
            </thead>
            <tbody>
              {groupByModule(permissions.data).map(([module, items]) => [
                <tr key={module}>
                  <td colSpan={3} className={styles.groupRow}>{moduleLabel(module)}</td>
                </tr>,
                ...items.map((p) => (
                  <tr key={p}>
                    <td data-label="Droit">{permissionLabel(p)}</td>
                    <td data-label="Administrateur">
                      <input type="checkbox" checked={selected.has(p)} onChange={() => toggle(p)}
                        aria-label={`Administrateur : ${permissionLabel(p)}`} />
                    </td>
                    <td data-label="Super administrateur">
                      <input type="checkbox" checked={superRole.permissions.includes(p)} disabled
                        aria-label={`Super administrateur : ${permissionLabel(p)}`} />
                    </td>
                  </tr>
                )),
              ])}
            </tbody>
          </table>
        </div>
      )}
    </section>
  )
}