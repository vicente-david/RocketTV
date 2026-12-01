import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { RegionBadge } from '../components/ui.jsx'

export default function Teams() {
  const [teams, setTeams] = useState([])
  const [error, setError] = useState(null)

  useEffect(() => {
    fetch('/api/team/')
      .then((res) => res.json())
      .then((data) => setTeams(data.teams))
      .catch((e) => setError(e.message))
  }, [])

  return (
    <>
      <h1>Teams</h1>
      {error && <p className="muted">Couldn't load teams: {error}</p>}
      {[...new Set(teams.map((t) => t.region_name))].map((region) => (
        <section key={region}>
          <h2>{region}</h2>
          <div className="grid">
            {teams.filter((t) => t.region_name === region).map((team) => (
              <Link key={team.team_id} to={`/teams/${team.team_id}`} className="card card-link">
                <b>{team.team_name}</b>
                <RegionBadge region={team.region_name} />
              </Link>
            ))}
          </div>
        </section>
      ))}
    </>
  )
}