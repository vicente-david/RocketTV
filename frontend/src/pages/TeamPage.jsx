import { Link, useParams } from 'react-router-dom'
import { api } from '../api.js'
import { useData } from '../hooks.js'
import { useAuth } from '../auth.jsx'
import { Loading, MatchRow, NotFound, RegionBadge, StatGrid } from '../components/ui.jsx'

export default function TeamPage() {
  const { id } = useParams()
  const { user, teams, follow, unfollow, favouriteTeamId, setFavourite, clearFavourite } = useAuth()
  const { data, loading } = useData(() => api.team(id), [id])
  if (loading) return <Loading />
  if (!data) return <NotFound what="team" />
  const following = teams.some((t) => t.team_id === +id)
  const toggle = () => (following ? unfollow(+id) : follow(+id)).catch((e) => alert(e.message))
  const favourite = favouriteTeamId === +id
  const toggleFav = () => (favourite ? clearFavourite() : setFavourite(+id)).catch((e) => alert(e.message))
  const { team, record, roster, matches } = data
  const current = roster.filter((p) => !p.end_date)
  const former = roster.filter((p) => p.end_date)
  return (
    <>
      <span className="h1Alt">
        <h1>{user?.role === 'viewer' && <button type="button" className="star" onClick={toggleFav} title={favourite ? 'Remove favourite' : 'Set as favourite'} aria-label={favourite ? 'Remove favourite' : 'Set as favourite'} aria-pressed={favourite}><svg viewBox="0 0 24 24" width="30" height="30" fill={favourite ? '#facc15' : 'none'} stroke={favourite ? '#facc15' : 'currentColor'} strokeWidth="2" strokeLinejoin="round"><path d="M12 2.5l2.9 6.1 6.6.8-4.9 4.6 1.3 6.6L12 17.3 6.1 20.6l1.3-6.6L2.5 9.4l6.6-.8z" /></svg></button>}{team.team_name} <RegionBadge region={team.region_name} /></h1>
      </span>
      {user?.role === 'viewer' && <div style={{ height: 48, marginBottom: 16 }}><button className={following ? 'btn ghost' : 'btn'} style={{ minWidth: 110, height: 40, boxSizing: 'border-box', display: 'inline-flex', alignItems: 'center', justifyContent: 'center', padding: '0 16px' }} onClick={toggle}>{following ? 'Unfollow' : 'Follow'}</button></div>}
      {!user && <p className="muted"><Link to="/login">Log in</Link> to follow this team.</p>}
      <StatGrid items={[['Series won', record.match_wins], ['Series lost', record.match_losses]]} />
      <h2>Current roster</h2>
      <div className="list">
        {current.map((p) => (
          <Link key={`${p.player_id}-${p.start_date}`} to={`/players/${p.player_id}`} className="row card-link">
            <b>{p.username}</b><span className="muted">{p.role} · {p.origin_country}</span>
          </Link>
        ))}
      </div>
      {!!former.length && <>
        <h2>Former players</h2>
        <div className="list">
          {former.map((p) => (
            <Link key={`${p.player_id}-${p.start_date}`} to={`/players/${p.player_id}`} className="row card-link">
              <b>{p.username}</b><span className="muted">{p.start_date} → {p.end_date}</span>
            </Link>
          ))}
        </div>
      </>}
      <h2>Results</h2>
      <div className="list">{matches.map((m) => <MatchRow key={`${m.tournament_id}-${m.match_id}`} m={m} />)}
        {!matches.length && <p className="muted">No matches played yet.</p>}</div>
    </>
  )
}
