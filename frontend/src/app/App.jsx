import { BrowserRouter } from 'react-router-dom'
import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import Sidebar from '../components/layout/Sidebar'
import Header from '../components/layout/Header'
import AppRoutes from './routes'
import styles from './App.module.css'

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      retry: 1,
      staleTime: 30_000,
    },
  },
})

export default function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <BrowserRouter>
        <div className={styles.layout}>
          <Sidebar />
          <div className={styles.main}>
            <Header />
            <main className={styles.content}>
              <AppRoutes />
            </main>
          </div>
        </div>
      </BrowserRouter>
    </QueryClientProvider>
  )
}
