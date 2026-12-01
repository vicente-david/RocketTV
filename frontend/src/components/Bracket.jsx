import { Link } from 'react-router-dom'

// Name a round by its distance from the final, so it works for any bracket size.
function roundName(round, lastRound) {
  const fromEnd = lastRound - round
  if (fromEnd === 0) return 'Final'
  if (fromEnd === 1) return 'Semifinals'
  if (fromEnd === 2) return 'Quarterfinals'
  return `Round ${round}`
}

export default function Bracket({ matches }) {
  // Only matches that have a place in the bracket.
  const placed = matches.filter((m) => m.round != null)
  if (!placed.length) return null

  // Group into rounds: rounds[0] = round 1, sorted top to bottom by slot.
  const lastRound = Math.max(...placed.map((m) => m.round))
  const rounds = []
  for (let r = 1; r <= lastRound; r++) {
    rounds.push(
      placed.filter((m) => m.round === r).sort((a, b) => a.bracket_slot - b.bracket_slot)
    )
  }

  return (
    <div className="bracket">
      {rounds.map((games, i) => (
        <div className="bracket-round" key={i}>
          <h3>{roundName(i + 1, lastRound)}</h3>
          <div className="bracket-matches">
            {games.map((m) => <BracketMatch key={m.match_id} m={m} />)}
          </div>
        </div>
      ))}
    </div>
  )
}

// One match card: both teams with their series score, the winner highlighted.
function BracketMatch({ m }) {
  const t1Win = m.team1_score > m.team2_score
  return (
    <Link to={`/matches/${m.tournament_id}/${m.match_id}`} className="bracket-match card-link">
      <span className={t1Win ? 'b-team win' : 'b-team'}>
        <span>{m.team1_name}</span><b>{m.team1_score}</b>
      </span>
      <span className={t1Win ? 'b-team' : 'b-team win'}>
        <span>{m.team2_name}</span><b>{m.team2_score}</b>
      </span>
      <span className="b-meta">Bo{m.best_of} · {m.date}</span>
    </Link>
  )
}