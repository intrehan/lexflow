// ============================================================================
// LexFlow Application Entry, Protected Router & Session Lifecycle
// ============================================================================

import { getSupabaseConfig } from './config.js';
import { getSupabaseClient } from './supabaseClient.js';
import { store, setState, subscribe, isAdmin } from './store.js';
import {
  fetchCurrentProfile,
  loadAllData,
  signOut,
  checkDueRemindersAndDeadlines,
} from './services/api.js';
import { startRealtimeSubscriptions, stopRealtimeSubscriptions } from './services/realtime.js';
import { renderAuthView } from './views/authView.js';
import { renderShell } from './components/shell.js';
import { renderDashboardView } from './views/dashboardView.js';
import { renderTasksView, openTaskFormModal, openTaskDetailDrawer } from './views/tasksView.js';
import { renderEmployeesView } from './views/employeesView.js';
import { renderClientsView } from './views/clientsView.js';
import { renderMattersView } from './views/mattersView.js';
import { renderCalendarView } from './views/calendarView.js';
import { renderDocumentsView } from './views/documentsView.js';
import { renderReportsView } from './views/reportsView.js';
import { renderActivityView } from './views/activityView.js';
import { renderNotificationsView } from './views/notificationsView.js';
import { renderProfileView } from './views/profileView.js';
import { toast } from './ui.js';

const VALID_ROUTES = new Set([
  '#/dashboard',
  '#/tasks',
  '#/employees',
  '#/clients',
  '#/matters',
  '#/calendar',
  '#/documents',
  '#/reports',
  '#/activity',
  '#/notifications',
  '#/profile',
]);

const ADMIN_ROUTES = new Set(['#/employees', '#/reports']);

let reminderInterval = null;

function normalizeRoute(hash) {
  const clean = (hash || '').split('?')[0];
  return VALID_ROUTES.has(clean) ? clean : '#/dashboard';
}

export function navigate(route) {
  const target = normalizeRoute(route);
  if (store.profile && ADMIN_ROUTES.has(target) && !isAdmin()) {
    toast('Access restricted: Administrator privileges required.', 'warning');
    window.location.hash = '#/dashboard';
    setState({ route: '#/dashboard' });
    return;
  }
  if (window.location.hash !== target) {
    window.location.hash = target;
  }
  setState({ route: target });
}

function renderActiveRoute(outlet) {
  switch (store.route) {
    case '#/dashboard':
      renderDashboardView(outlet, {
        onNavigate: navigate,
        onOpenTaskDetail: (id) => openTaskDetailDrawer(id),
        onOpenNewTask: () => openTaskFormModal(),
      });
      break;
    case '#/tasks':
      renderTasksView(outlet);
      break;
    case '#/employees':
      renderEmployeesView(outlet);
      break;
    case '#/clients':
      renderClientsView(outlet);
      break;
    case '#/matters':
      renderMattersView(outlet);
      break;
    case '#/calendar':
      renderCalendarView(outlet);
      break;
    case '#/documents':
      renderDocumentsView(outlet);
      break;
    case '#/reports':
      renderReportsView(outlet);
      break;
    case '#/activity':
      renderActivityView(outlet);
      break;
    case '#/notifications':
      renderNotificationsView(outlet, navigate);
      break;
    case '#/profile':
      renderProfileView(outlet);
      break;
    default:
      renderDashboardView(outlet, {
        onNavigate: navigate,
        onOpenTaskDetail: (id) => openTaskDetailDrawer(id),
        onOpenNewTask: () => openTaskFormModal(),
      });
  }
}

function renderApp() {
  const appRoot = document.getElementById('app');
  if (!appRoot) return;

  if (store.loading) {
    appRoot.innerHTML = `
      <div class="boot-screen">
        <div class="boot-card glass-panel">
          <div class="spinner spinner--lg"></div>
          <div class="boot-title">LexFlow</div>
          <div class="boot-subtitle">Loading Mulani Law Associates Workspace…</div>
        </div>
      </div>
    `;
    return;
  }

  if (!store.session || !store.profile) {
    renderAuthView(appRoot, handleAuthenticated);
    return;
  }

  // Preserve active search input focus across realtime store updates
  const activeEl = document.activeElement;
  const focusedId = activeEl && appRoot.contains(activeEl) && activeEl.id ? activeEl.id : null;
  const selStart = focusedId && typeof activeEl.selectionStart === 'number' ? activeEl.selectionStart : null;

  const outlet = renderShell(appRoot, navigate, () => openTaskFormModal());
  if (outlet) {
    renderActiveRoute(outlet);
  }

  if (focusedId) {
    const nextEl = document.getElementById(focusedId);
    if (nextEl) {
      nextEl.focus();
      if (selStart !== null && typeof nextEl.setSelectionRange === 'function') {
        try { nextEl.setSelectionRange(selStart, selStart); } catch {}
      }
    }
  }
}

async function handleAuthenticated() {
  const sb = getSupabaseClient();
  if (!sb) return;

  setState({ loading: true });
  try {
    const { data: { session } } = await sb.auth.getSession();
    if (!session?.user) {
      setState({ loading: false, session: null, profile: null });
      return;
    }

    const profile = await fetchCurrentProfile(session.user.id);
    if (!profile || !profile.is_active) {
      await signOut();
      toast('Account inactive or profile missing.', 'error');
      setState({ loading: false });
      return;
    }

    const route = normalizeRoute(window.location.hash);
    const safeRoute = ADMIN_ROUTES.has(route) && profile.role !== 'admin' ? '#/dashboard' : route;

    setState({ session, profile, route: safeRoute });
    await loadAllData();
    startRealtimeSubscriptions();
    await checkDueRemindersAndDeadlines().catch(() => {});

    clearInterval(reminderInterval);
    reminderInterval = setInterval(() => {
      checkDueRemindersAndDeadlines().catch(() => {});
    }, 60000);
  } catch (err) {
    console.error('Session hydration failed:', err);
    toast(err.message || 'Could not load workspace.', 'error');
  } finally {
    setState({ loading: false });
  }
}

async function boot() {
  subscribe(renderApp);

  window.addEventListener('hashchange', () => {
    if (!store.profile) return;
    const next = normalizeRoute(window.location.hash);
    if (ADMIN_ROUTES.has(next) && !isAdmin()) {
      toast('Administrator privileges required.', 'warning');
      window.location.hash = '#/dashboard';
      return;
    }
    setState({ route: next, notifPopoverOpen: false });
  });

  document.addEventListener('click', (e) => {
    if (store.notifPopoverOpen && !e.target.closest('.notif-wrapper')) {
      setState({ notifPopoverOpen: false });
    }
  });

  const cfg = getSupabaseConfig();
  if (!cfg.isConfigured) {
    setState({ loading: false, session: null, profile: null });
    return;
  }

  const sb = getSupabaseClient();
  sb.auth.onAuthStateChange((event) => {
    if (event === 'SIGNED_OUT') {
      clearInterval(reminderInterval);
      stopRealtimeSubscriptions();
      setState({ session: null, profile: null, loading: false });
    }
  });

  await handleAuthenticated();
}

boot();
