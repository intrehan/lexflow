// ============================================================================
// LexFlow Central Reactive Store
// ============================================================================

const listeners = new Set();

export const store = {
  loading: true,
  bootError: null,
  session: null,
  profile: null, // Current logged-in user's profile
  route: '#/dashboard',

  // Core Firm Datasets (synced from Supabase)
  profiles: [],
  clients: [],
  matters: [],
  tasks: [],
  documents: [],
  notifications: [],
  reminders: [],
  activityLogs: [],

  // UI state
  realtimeConnected: false,
  notifPopoverOpen: false,
};

export function subscribe(fn) {
  listeners.add(fn);
  return () => listeners.delete(fn);
}

export function setState(patch) {
  Object.assign(store, patch);
  for (const fn of listeners) {
    try {
      fn(store);
    } catch (err) {
      console.error('Store listener error:', err);
    }
  }
}

export function isAdmin() {
  return store.profile?.role === 'admin' && store.profile?.is_active !== false;
}

export function getProfileById(id) {
  return store.profiles.find((p) => p.id === id) || null;
}

export function getClientById(id) {
  return store.clients.find((c) => c.id === id) || null;
}

export function getMatterById(id) {
  return store.matters.find((m) => m.id === id) || null;
}

export function getTaskById(id) {
  return store.tasks.find((t) => t.id === id) || null;
}

export function getUnreadNotificationsCount() {
  if (!store.profile) return 0;
  return store.notifications.filter((n) => n.user_id === store.profile.id && !n.is_read).length;
}
