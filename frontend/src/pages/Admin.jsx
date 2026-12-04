import { Navigate } from 'react-router-dom'
import { useAuth } from '../auth.jsx'

export default function Admin() {
  const { user, ready } = useAuth()
  if (!ready) return <p className="muted">Loading...</p>
  if (!user || user.role !== 'admin') return <Navigate to="/login" replace />
  return (
    <>
      <h1>Admin</h1>
      <p>Signed in as <b>{user.username}</b>.</p>
      <p className="muted">admin tools here.</p>
    </>
  )
}
