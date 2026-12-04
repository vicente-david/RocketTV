import { Link, Navigate } from 'react-router-dom'
import { useAuth } from '../auth.jsx'

export default function Account() {
  const { user, ready, teams, unfollow } = useAuth()
  if (!ready) return <p className="muted">Loading...</p>
  if (!user) return <Navigate to="/login" replace />
  if (user.role === 'admin') return <Navigate to="/admin" replace />
  return (
    <>
      <h1>{user.username}</h1>
      <h2>Followed teams</h2>
      <div className="list">
        {teams.map((t) => (
          <div key={t.team_id} className="row">
            <Link to={`/teams/${t.team_id}`}><b>{t.team_name}</b> <span className="muted">{t.region_name}</span></Link>
            <button className="btn ghost" onClick={() => unfollow(t.team_id).catch((e) => alert(e.message))}>Unfollow</button>
          </div>
        ))}
        {!teams.length && <p className="muted">Not following any team yet.</p>}
      </div>
      <h2>Favourite team</h2>
      <p className="muted">backend for this doesnt exist yet well change this once its finished</p>
    </>
  )
}
