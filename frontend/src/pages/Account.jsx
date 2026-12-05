import { Link, Navigate } from 'react-router-dom'
import { api } from '../api.js'
import { useData } from '../hooks.js'
import { useAuth } from '../auth.jsx'

export default function Account() {
  const { user, ready, teams, unfollow, favouriteTeamId, clearFavourite } = useAuth()
  const { data: allTeams } = useData(() => api.teams(), [])
  if (!ready) return <p className="muted">Loading...</p>
  if (!user) return <Navigate to="/login" replace />
  if (user.role === 'admin') return <Navigate to="/admin" replace />
  const favTeam = favouriteTeamId == null ? null : (allTeams?.teams || []).find((t) => t.team_id === favouriteTeamId) || { team_id: favouriteTeamId, team_name: `Team #${favouriteTeamId}`, region_name: '' }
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
      {favTeam
        ? <div className="list"><div className="row">
            <Link to={`/teams/${favTeam.team_id}`}><b>{favTeam.team_name}</b> <span className="muted">{favTeam.region_name}</span></Link>
            <button className="btn ghost" onClick={() => clearFavourite().catch((e) => alert(e.message))}>Clear</button>
          </div></div>
        : <p className="muted">No favourite team yet.</p>}
    </>
  )
}
