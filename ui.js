// ============================================================================
// LexFlow UI Primitives: Toasts, Modals, Drawers, Confirmations
// ============================================================================

import { icon } from './icons.js';
import { esc } from './utils.js';

export function toast(message, type = 'info', title = '') {
  const root = document.getElementById('toast-root');
  if (!root) return;

  const titles = {
    success: title || 'Success',
    error: title || 'Error',
    warning: title || 'Notice',
    info: title || 'Update',
  };
  const iconNames = {
    success: 'check',
    error: 'alert',
    warning: 'alert',
    info: 'bell',
  };
  const colors = {
    success: 'var(--success)',
    error: 'var(--danger)',
    warning: 'var(--warning)',
    info: 'var(--cyan)',
  };

  const el = document.createElement('div');
  el.className = `toast toast--${type}`;
  el.innerHTML = `
    <div style="color:${colors[type] || colors.info};margin-top:2px;">${icon(iconNames[type] || 'bell', 18)}</div>
    <div style="flex:1;min-width:0;">
      <div class="toast-title">${esc(titles[type] || titles.info)}</div>
      <div class="toast-msg">${esc(message)}</div>
    </div>
    <button type="button" class="btn btn--ghost btn--sm" style="padding:4px;" aria-label="Dismiss">${icon('x', 15)}</button>
  `;

  const remove = () => {
    el.style.opacity = '0';
    el.style.transform = 'translateY(8px)';
    el.style.transition = 'all 180ms ease';
    setTimeout(() => el.remove(), 180);
  };

  el.querySelector('button').addEventListener('click', remove);
  root.appendChild(el);
  setTimeout(remove, 4800);
}

export function openModal({ title, bodyHtml, footerHtml = '', size = '', onMount = null }) {
  const root = document.getElementById('modal-root');
  if (!root) return;

  root.innerHTML = `
    <div class="overlay-backdrop" id="active-modal-backdrop">
      <div class="modal ${size ? `modal--${size}` : ''}" role="dialog" aria-modal="true">
        <div class="modal-header">
          <h3 class="modal-title">${esc(title)}</h3>
          <button type="button" class="btn btn--icon" id="modal-close-btn" aria-label="Close modal">${icon('x', 18)}</button>
        </div>
        <div class="modal-body">${bodyHtml}</div>
        ${footerHtml ? `<div class="modal-footer">${footerHtml}</div>` : ''}
      </div>
    </div>
  `;

  const backdrop = document.getElementById('active-modal-backdrop');
  const closeBtn = document.getElementById('modal-close-btn');
  closeBtn.addEventListener('click', closeModal);
  backdrop.addEventListener('click', (e) => {
    if (e.target === backdrop) closeModal();
  });

  if (typeof onMount === 'function') {
    onMount(root);
  }
}

export function closeModal() {
  const root = document.getElementById('modal-root');
  if (root) root.innerHTML = '';
}

export function openDrawer({ title, subtitle = '', bodyHtml, onMount = null }) {
  const root = document.getElementById('drawer-root');
  if (!root) return;

  root.innerHTML = `
    <div class="drawer-backdrop" id="active-drawer-backdrop">
      <aside class="drawer" role="dialog" aria-modal="true">
        <div class="modal-header">
          <div>
            <h3 class="modal-title">${esc(title)}</h3>
            ${subtitle ? `<div class="text-muted" style="font-size:0.8rem;margin-top:2px;">${esc(subtitle)}</div>` : ''}
          </div>
          <button type="button" class="btn btn--icon" id="drawer-close-btn" aria-label="Close panel">${icon('x', 18)}</button>
        </div>
        <div class="modal-body">${bodyHtml}</div>
      </aside>
    </div>
  `;

  const backdrop = document.getElementById('active-drawer-backdrop');
  document.getElementById('drawer-close-btn').addEventListener('click', closeDrawer);
  backdrop.addEventListener('click', (e) => {
    if (e.target === backdrop) closeDrawer();
  });

  if (typeof onMount === 'function') {
    onMount(root);
  }
}

export function closeDrawer() {
  const root = document.getElementById('drawer-root');
  if (root) root.innerHTML = '';
}

export function confirmDialog({ title, message, confirmLabel = 'Confirm', danger = true }) {
  return new Promise((resolve) => {
    const root = document.getElementById('confirm-root');
    if (!root) return resolve(false);

    root.innerHTML = `
      <div class="overlay-backdrop" id="confirm-backdrop" style="z-index:110;">
        <div class="modal modal--sm" role="alertdialog" aria-modal="true">
          <div class="modal-header">
            <h3 class="modal-title">${esc(title)}</h3>
            <button type="button" class="btn btn--icon" id="confirm-x">${icon('x', 17)}</button>
          </div>
          <div class="modal-body">
            <p class="text-secondary">${esc(message)}</p>
          </div>
          <div class="modal-footer">
            <button type="button" class="btn btn--secondary" id="confirm-cancel">Cancel</button>
            <button type="button" class="btn ${danger ? 'btn--danger' : 'btn--primary'}" id="confirm-ok">${esc(confirmLabel)}</button>
          </div>
        </div>
      </div>
    `;

    const finish = (val) => {
      root.innerHTML = '';
      resolve(val);
    };

    document.getElementById('confirm-x').addEventListener('click', () => finish(false));
    document.getElementById('confirm-cancel').addEventListener('click', () => finish(false));
    document.getElementById('confirm-ok').addEventListener('click', () => finish(true));
    document.getElementById('confirm-backdrop').addEventListener('click', (e) => {
      if (e.target.id === 'confirm-backdrop') finish(false);
    });
  });
}

export function emptyStateHtml({ iconName = 'fileText', title = 'No records found', message = '', actionHtml = '' }) {
  return `
    <div class="empty-state">
      <div class="empty-icon">${icon(iconName, 24)}</div>
      <h4 style="font-size:1rem;">${esc(title)}</h4>
      ${message ? `<p style="max-width:380px;font-size:0.86rem;">${esc(message)}</p>` : ''}
      ${actionHtml ? `<div style="margin-top:8px;">${actionHtml}</div>` : ''}
    </div>
  `;
}

export function loadingHtml(label = 'Loading workspace data…') {
  return `
    <div class="loading-box">
      <div class="spinner"></div>
      <span>${esc(label)}</span>
    </div>
  `;
}
