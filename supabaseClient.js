// ============================================================================
// LexFlow Supabase Client Singleton
// ============================================================================

import { getSupabaseConfig } from './config.js';

let clientInstance = null;
let lastConfigKey = '';

export function getSupabaseClient() {
  const cfg = getSupabaseConfig();
  if (!cfg.isConfigured) {
    clientInstance = null;
    lastConfigKey = '';
    return null;
  }
  const key = `${cfg.url}|${cfg.anonKey}`;
  if (clientInstance && lastConfigKey === key) {
    return clientInstance;
  }
  if (!window.supabase || typeof window.supabase.createClient !== 'function') {
    throw new Error('Supabase JS library failed to load. Check network access.');
  }
  clientInstance = window.supabase.createClient(cfg.url, cfg.anonKey, {
    auth: {
      persistSession: true,
      autoRefreshToken: true,
      detectSessionInUrl: true,
    },
  });
  lastConfigKey = key;
  return clientInstance;
}

/**
 * Ephemeral non-persisting client used strictly when an Admin creates
 * an employee account via fallback signUp so the Admin's own session
 * in the main client is never overwritten.
 */
export function createEphemeralAuthClient() {
  const cfg = getSupabaseConfig();
  if (!cfg.isConfigured) {
    throw new Error('Supabase is not configured.');
  }
  return window.supabase.createClient(cfg.url, cfg.anonKey, {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
      detectSessionInUrl: false,
      storageKey: `lexflow_ephemeral_${Date.now()}`,
    },
  });
}

export function resetSupabaseClient() {
  clientInstance = null;
  lastConfigKey = '';
}
