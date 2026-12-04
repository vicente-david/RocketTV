import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { Chips } from '../components/ui.jsx'
import { useAuth } from '../auth.jsx'

export default function Login() {
  const { login, register: doRegister } = useAuth()
  const navigate = useNavigate()
  const [role, setRole] = useState('viewer')
  const [mode, setMode] = useState('login')
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)
  const register = role === 'viewer' && mode === 'register'

  async function submit(e) {
    e.preventDefault()
    const f = new FormData(e.target)
    setError(''); setBusy(true)
    try {
      if (register) await doRegister(f.get('username'), f.get('email'), f.get('password'))
      else await login(role, f.get('username'), f.get('password'))
      navigate(role === 'admin' ? '/admin' : '/account')
    } catch (err) { setError(err.message) } finally { setBusy(false) }
  }

  return (
    <div className='loginContainer'>
      <h1>{register ? 'Create account' : role === 'admin' ? 'Admin log in' : 'Log in'}</h1>
      <Chips options={[['viewer', 'Viewer'], ['admin', 'Admin']]} value={role} onChange={(r) => { setRole(r); setMode('login'); setError('') }} />
      <form className="form" onSubmit={submit}>
        <label className="field">Username<input name="username" required maxLength={25} autoComplete="username" /></label>
        {register && <label className="field">Email<input name="email" type="email" required autoComplete="email" /></label>}
        <label className="field">Password<input name="password" type="password" required minLength={register ? 8 : undefined} autoComplete={register ? 'new-password' : 'current-password'} /></label>
        <button className="btn" type="submit" disabled={busy}>{register ? 'Register' : 'Log in'}</button>
        {error && <p role="alert" style={{ color: '#ff6b6b' }}>{error}</p>}
      </form>
      {role === 'viewer' && (
        <p className="muted">{register ? 'Have an account?' : 'New here?'}{' '}
          <button className="link" onClick={() => { setMode(register ? 'login' : 'register'); setError('') }}>{register ? 'Log in' : 'Create an account'}</button>
          {' '}or just keep browsing as a guest.</p>
      )}
    </div>
  )
}
