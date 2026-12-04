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
