import { Routes, Route } from 'react-router-dom'
import HealthPage from '../pages/HealthPage'

// Les routes seront ajoutées tâche par tâche
export default function AppRoutes() {
  return (
    <Routes>
      <Route path="/" element={<HealthPage />} />
    </Routes>
  )
}
