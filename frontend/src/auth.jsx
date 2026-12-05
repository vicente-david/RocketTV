import { createContext, useCallback, useContext, useEffect, useState } from 'react'

const AuthCtx = createContext(null)
export const useAuth = () => useContext(AuthCtx)

async function post(path, body) {
  const res = await fetch(path, { method: 'POST', credentials: 'same-origin', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body || {}) })
  let data = {}
  try { data = await res.json() } catch { /* non-json */ }
  if (!res.ok) throw new Error(data.error || `Request failed (${res.status})`)
  return data
}

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null)
  const [ready, setReady] = useState(false)
  const [teams, setTeams] = useState([])
  const [favouriteTeamId, setFavouriteTeamId] = useState(null)

  const loadTeams = useCallback(async () => {
    try {
      const res = await fetch('/api/me/teams/', { credentials: 'same-origin' })
      setTeams(res.ok ? (await res.json()).teams || [] : [])
    } catch { setTeams([]) }
  }, [])

  useEffect(() => {
    fetch('/api/auth/me/', { credentials: 'same-origin' })
      .then((r) => r.json()).then((d) => setUser(d.user || null)).catch(() => {}).finally(() => setReady(true))
  }, [])
  useEffect(() => { setFavouriteTeamId(user?.favourite_team_id ?? null) }, [user])
  useEffect(() => { if (user?.role === 'viewer') loadTeams(); else setTeams([]) }, [user, loadTeams])

  const login = async (role, username, password) => setUser((await post('/api/auth/login/', { role, username, password })).user)
  const register = async (username, email, password) => setUser((await post('/api/auth/register/', { username, email, password })).user)
  const logout = async () => { try { await post('/api/auth/logout/') } finally { setUser(null) } }
  const follow = async (id) => { await post(`/api/teams/${id}/follow/`); await loadTeams() }
  const unfollow = async (id) => { await post(`/api/teams/${id}/unfollow/`); await loadTeams() }
  // favourite team: POST /api/me/favourite/ {team_id}; null clears it (proposed contract, see BACKEND_SUGGESTION_for_chencho.md)
  const setFavourite = async (id) => { const d = await post('/api/me/favourite/', { team_id: id }); setFavouriteTeamId(d.favourite_team_id ?? id) }
  const clearFavourite = async () => { await post('/api/me/favourite/', { team_id: null }); setFavouriteTeamId(null) }

  return <AuthCtx.Provider value={{ user, ready, teams, favouriteTeamId, setFavourite, clearFavourite, login, register, logout, follow, unfollow }}>{children}</AuthCtx.Provider>
}
