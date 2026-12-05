import { useEffect, useState } from 'react'
import { Link, Navigate } from 'react-router-dom'
import { useAuth } from '../auth.jsx'

async function send(path, body) {
  const res = await fetch(path, { method: 'POST', credentials: 'same-origin', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) })
  let data = {}
  try { data = await res.json() } catch { /* non-json */ }
  if (!res.ok) throw new Error(data.error || `Request failed (${res.status})`)
  return data
}

async function getJson(path) {
  const res = await fetch(path, { credentials: 'same-origin' })
  if (!res.ok) throw new Error(`Request failed (${res.status})`)
  return res.json()
}

const tName = (t) => t.name || `Tournament ${t.tournament_id}`

function Status({ s }) {
  if (!s) return null
  return <div role={s.ok ? 'status' : 'alert'} className={`admin-banner ${s.ok ? 'ok' : 'err'}`}>{s.text}</div>
}

function AddMatch({ teams, tournaments, onCreated }) {
  const [status, setStatus] = useState(null)
  const [busy, setBusy] = useState(false)

  async function submit(e) {
    e.preventDefault()
    const form = e.target
    const f = new FormData(form)
    const tid = Number(f.get('tournament'))
    setStatus(null); setBusy(true)
    try {
      const data = await send(`/api/tournaments/${tid}/matches/`, {
        team1_id: Number(f.get('team1')), team2_id: Number(f.get('team2')), best_of: Number(f.get('best_of')),
      })
      setStatus({ ok: true, text: `Match #${data.match_id} created in tournament ${tid}.` })
      onCreated(tid)
    } catch (err) { setStatus({ ok: false, text: err.message }) } finally { setBusy(false) }
  }

  return (
    <form className="admin-card" onSubmit={submit}>
      <div className="admin-card-head"><h2>Add match</h2><p className="muted">Schedule a new series.</p></div>
      <Status s={status} />
      <label className="field">Tournament
        <select name="tournament" required defaultValue="">
          <option value="" disabled>Select tournament</option>
          {tournaments.map((t) => <option key={t.tournament_id} value={t.tournament_id}>{tName(t)}</option>)}
        </select>
      </label>
      <div className="admin-row">
      <label className="field">Team 1
        <select name="team1" required defaultValue="">
          <option value="" disabled>Select team</option>
          {teams.map((t) => <option key={t.team_id} value={t.team_id}>{t.team_name}</option>)}
        </select>
      </label>
      <label className="field">Team 2
        <select name="team2" required defaultValue="">
          <option value="" disabled>Select team</option>
          {teams.map((t) => <option key={t.team_id} value={t.team_id}>{t.team_name}</option>)}
        </select>
      </label>
      </div>
      <label className="field">Best of
        <select name="best_of" defaultValue="7"><option value="5">5</option><option value="7">7</option></select>
      </label>
      <button className="btn" type="submit" disabled={busy}>{busy ? 'Adding...' : 'Add match'}</button>
    </form>
  )
}

function AddGame({ tournaments, refreshKey }) {
  const [tid, setTid] = useState('')
  const [matches, setMatches] = useState([])
  const [mid, setMid] = useState('')
  const [status, setStatus] = useState(null)
  const [busy, setBusy] = useState(false)
  const [reload, setReload] = useState(0)

  useEffect(() => {
    setMid('')
    if (!tid) { setMatches([]); return }
    getJson(`/api/tournaments/${tid}/`).then((d) => setMatches(d.matches || [])).catch(() => setMatches([]))
  }, [tid, refreshKey, reload])

  const match = matches.find((m) => String(m.match_id) === mid)

  async function submit(e) {
    e.preventDefault()
    const form = e.target
    const f = new FormData(form)
    setStatus(null); setBusy(true)
    try {
      const data = await send(`/api/matches/${tid}/${mid}/games/`, {
        team1_score: Number(f.get('team1_score')), team2_score: Number(f.get('team2_score')), date: f.get('date') || null,
      })
      setStatus({ ok: true, text: `Game #${data.game_id} added to match ${mid}. Series score updated.` })
      form.reset()
      setReload((n) => n + 1)
    } catch (err) { setStatus({ ok: false, text: err.message }) } finally { setBusy(false) }
  }

  return (
    <form className="admin-card" onSubmit={submit}>
      <div className="admin-card-head"><h2>Add game</h2><p className="muted">Record a game result.</p></div>
      <Status s={status} />
      <label className="field">Tournament
        <select value={tid} onChange={(e) => { setTid(e.target.value); setStatus(null) }} required>
          <option value="" disabled>Select tournament</option>
          {tournaments.map((t) => <option key={t.tournament_id} value={t.tournament_id}>{tName(t)}</option>)}
        </select>
      </label>
      <label className="field">Match
        <select value={mid} onChange={(e) => { setMid(e.target.value); setStatus(null) }} required disabled={!tid}>
          <option value="" disabled>{tid ? (matches.length ? 'Select match' : 'No matches yet') : 'Pick a tournament first'}</option>
          {matches.map((m) => <option key={m.match_id} value={m.match_id}>#{m.match_id} {m.team1_name} vs {m.team2_name} ({m.team1_score}-{m.team2_score}, BO{m.best_of})</option>)}
        </select>
      </label>
      {match && <p className="admin-series">Series: <b>{match.team1_name} {match.team1_score} - {match.team2_score} {match.team2_name}</b></p>}
      <div className="admin-row">
        <label className="field">{match ? match.team1_name : 'Team 1'} score<input name="team1_score" type="number" min="0" required /></label>
        <label className="field">{match ? match.team2_name : 'Team 2'} score<input name="team2_score" type="number" min="0" required /></label>
      </div>
      <label className="field">Date<input name="date" type="date" required /></label>
      <button className="btn" type="submit" disabled={busy || !mid}>{busy ? 'Adding...' : 'Add game'}</button>
    </form>
  )
}

function Tile({ label, value }) {
  return <div className="admin-tile"><span className="admin-tile-label">{label}</span><b className="admin-tile-value">{value ?? '–'}</b></div>
}

export default function Admin() {
  const { user, ready } = useAuth()
  const [teams, setTeams] = useState([])
  const [tournaments, setTournaments] = useState([])
  const [recent, setRecent] = useState([])
  const [matchCount, setMatchCount] = useState(null)
  const [loadError, setLoadError] = useState('')
  const [refreshKey, setRefreshKey] = useState(0)

  useEffect(() => {
    if (!user || user.role !== 'admin') return
    Promise.all([getJson('/api/team/'), getJson('/api/tournaments/')])
      .then(([t, tr]) => { setTeams(t.teams || []); setTournaments(tr.tournaments || []) })
      .catch((err) => setLoadError(err.message))
  }, [user])

  // recent matches + total match count; refreshed whenever a match/game is added
  useEffect(() => {
    if (!user || user.role !== 'admin') return
    getJson('/api/matches/recent/').then((d) => setRecent(d.matches || [])).catch(() => setRecent([]))
  }, [user, refreshKey])

  useEffect(() => {
    if (!tournaments.length) return
    Promise.all(tournaments.map((t) => getJson(`/api/tournaments/${t.tournament_id}/`).then((d) => (d.matches || []).length).catch(() => 0)))
      .then((counts) => setMatchCount(counts.reduce((a, b) => a + b, 0)))
  }, [tournaments, refreshKey])

  if (!ready) return <p className="muted">Loading...</p>
  if (!user || user.role !== 'admin') return <Navigate to="/login" replace />
  return (
    <>
      <header className="admin-header">
        <div>
          <h1>Admin Dashboard</h1>
          <p className="muted">Hello <b>{user.username}</b></p>
        </div>
      </header>
      {loadError && <div role="alert" className="admin-banner err">Could not load teams/tournaments: {loadError}</div>}
      <div className="admin-tiles">
        <Tile label="Teams" value={teams.length || null} />
        <Tile label="Tournaments" value={tournaments.length || null} />
        <Tile label="Matches" value={matchCount} />
      </div>
      <div className="admin-grid">
        <AddMatch teams={teams} tournaments={tournaments} onCreated={() => setRefreshKey((n) => n + 1)} />
        <AddGame tournaments={tournaments} refreshKey={refreshKey} />
      </div>
    </>
  )
}
