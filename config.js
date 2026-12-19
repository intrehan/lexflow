// ============================================================================
// LexFlow Configuration — Mulani Law Associates
// SECURITY NOTE: Never put a Supabase service_role key in frontend code.
// Only use your project's public URL and public ANON key.
// ============================================================================

export const DEFAULT_CONFIG = {
  // Optional: fill these in for zero-setup deployment, or configure in-app on the login page.
  SUPABASE_URL: '',
  SUPABASE_ANON_KEY: '',
  STORAGE_BUCKET: 'lexflow-documents',
  FIRM_NAME: 'Mulani Law Associates',
  PRODUCT_NAME: 'LexFlow',
};

const LS_URL_KEY = 'lexflow_supabase_url';
const LS_ANON_KEY = 'lexflow_supabase_anon_key';

function decodeJwtPayload(token) {
  try {
    const parts = String(token || '').split('.');
    if (parts.length !== 3) return null;
    const base64 = parts[1].replace(/-/g, '+').replace(/_/g, '/');
    const json = decodeURIComponent(
      atob(base64)
        .split('')
        .map((c) => '%' + ('00' + c.charCodeAt(0).toString(16)).slice(-2))
        .join('')
    );
    return JSON.parse(json);
  } catch {
    return null;
  }
}

export function isServiceRoleKey(key) {
  const payload = decodeJwtPayload(key);
  if (payload && payload.role === 'service_role') return true;
  if (String(key || '').startsWith('sb_secret_')) return true;
  return false;
}

export function getSupabaseConfig() {
  const url = (localStorage.getItem(LS_URL_KEY) || DEFAULT_CONFIG.SUPABASE_URL || '').trim();
  const anonKey = (localStorage.getItem(LS_ANON_KEY) || DEFAULT_CONFIG.SUPABASE_ANON_KEY || '').trim();
  return {
    url,
    anonKey,
    bucket: DEFAULT_CONFIG.STORAGE_BUCKET,
    isConfigured: Boolean(url && anonKey && !isServiceRoleKey(anonKey)),
  };
}

export function saveSupabaseConfig(url, anonKey) {
  const cleanUrl = String(url || '').trim().replace(/\/+$/, '');
  const cleanKey = String(anonKey || '').trim();

  if (!cleanUrl || !/^https?:\/\/.+/i.test(cleanUrl)) {
    throw new Error('Please enter a valid Supabase Project URL (https://...).');
  }
  if (!cleanKey) {
    throw new Error('Please enter your Supabase public Anon Key.');
  }
  if (isServiceRoleKey(cleanKey)) {
    throw new Error('Security Error: Never enter a service_role or secret key in the frontend. Use only the public anon key.');
  }

  localStorage.setItem(LS_URL_KEY, cleanUrl);
  localStorage.setItem(LS_ANON_KEY, cleanKey);
}

export function clearSupabaseConfig() {
  localStorage.removeItem(LS_URL_KEY);
  localStorage.removeItem(LS_ANON_KEY);
}
