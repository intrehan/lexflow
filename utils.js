// ============================================================================
// LexFlow Utilities & Formatters
// ============================================================================

export function esc(value) {
  return String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

export function initials(name) {
  const parts = String(name || 'U').trim().split(/\s+/).filter(Boolean);
  if (parts.length === 0) return 'U';
  if (parts.length === 1) return parts[0].slice(0, 2).toUpperCase();
  return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
}

export function formatDate(dateInput) {
  if (!dateInput) return '—';
  const d = new Date(dateInput);
  if (Number.isNaN(d.getTime())) return '—';
  return d.toLocaleDateString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
  });
}

export function formatDateTime(dateInput) {
  if (!dateInput) return '—';
  const d = new Date(dateInput);
  if (Number.isNaN(d.getTime())) return '—';
  return d.toLocaleString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

export function toInputDate(dateInput) {
  if (!dateInput) return '';
  const d = new Date(dateInput);
  if (Number.isNaN(d.getTime())) return '';
  const pad = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
}

export function toInputDateTimeLocal(dateInput) {
  if (!dateInput) return '';
  const d = new Date(dateInput);
  if (Number.isNaN(d.getTime())) return '';
  const pad = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export function relativeTime(dateInput) {
  if (!dateInput) return '';
  const d = new Date(dateInput);
  const diffSec = Math.floor((Date.now() - d.getTime()) / 1000);
  if (diffSec < 60) return 'Just now';
  if (diffSec < 3600) return `${Math.floor(diffSec / 60)}m ago`;
  if (diffSec < 86400) return `${Math.floor(diffSec / 3600)}h ago`;
  if (diffSec < 604800) return `${Math.floor(diffSec / 86400)}d ago`;
  return formatDate(dateInput);
}

export function isTaskOverdue(task) {
  if (!task || task.status === 'Completed' || !task.deadline) return false;
  return new Date(task.deadline).getTime() < Date.now();
}

export function isTaskDueSoon(task, days = 7) {
  if (!task || task.status === 'Completed' || !task.deadline) return false;
  const now = Date.now();
  const dl = new Date(task.deadline).getTime();
  return dl >= now && dl <= now + days * 86400 * 1000;
}

export function generateReferenceNumber(existingTasks = []) {
  const year = new Date().getFullYear();
  const prefix = `MLA-${year}-`;
  let maxNum = 0;
  for (const t of existingTasks) {
    if (String(t.reference_number || '').startsWith(prefix)) {
      const n = parseInt(t.reference_number.slice(prefix.length), 10);
      if (!Number.isNaN(n) && n > maxNum) maxNum = n;
    }
  }
  return `${prefix}${String(maxNum + 1).padStart(3, '0')}`;
}

export function statusBadge(status) {
  const map = {
    'Pending': 'badge--pending',
    'In Progress': 'badge--progress',
    'Review': 'badge--review',
    'Completed': 'badge--completed',
  };
  return `<span class="badge ${map[status] || 'badge--pending'}">${esc(status)}</span>`;
}

export function priorityBadge(priority) {
  const map = {
    'Low': 'badge--low',
    'Medium': 'badge--medium',
    'High': 'badge--high',
    'Urgent': 'badge--urgent',
  };
  return `<span class="badge ${map[priority] || 'badge--medium'}">${esc(priority)}</span>`;
}

export function caseStatusBadge(status) {
  const map = {
    'Active': 'badge--progress',
    'Pending': 'badge--review',
    'On Hold': 'badge--high',
    'Closed': 'badge--completed',
    'Disposed': 'badge--pending',
  };
  return `<span class="badge ${map[status] || 'badge--pending'}">${esc(status)}</span>`;
}

export function formatBytes(bytes) {
  const n = Number(bytes || 0);
  if (n < 1024) return `${n} B`;
  if (n < 1024 * 1024) return `${(n / 1024).toFixed(1)} KB`;
  return `${(n / (1024 * 1024)).toFixed(2)} MB`;
}

export function detectFileCategory(fileName = '', mimeType = '') {
  const ext = String(fileName).split('.').pop().toLowerCase();
  if (ext === 'pdf' || mimeType.includes('pdf')) return 'PDF';
  if (['doc', 'docx'].includes(ext) || mimeType.includes('word')) return 'Word';
  if (['xls', 'xlsx', 'csv'].includes(ext) || mimeType.includes('sheet') || mimeType.includes('excel')) return 'Excel';
  if (['png', 'jpg', 'jpeg', 'webp'].includes(ext) || mimeType.startsWith('image/')) return 'Image';
  return 'Document';
}

export const WORK_CATEGORIES = [
  'Litigation',
  'Corporate & M&A',
  'Legal Research',
  'Drafting & Contracts',
  'Compliance & Regulatory',
  'Arbitration & Mediation',
  'Real Estate & Property',
  'Intellectual Property',
  'Tax & Advisory',
  'Client Consultation',
];

export const TASK_STATUSES = ['Pending', 'In Progress', 'Review', 'Completed'];
export const PRIORITIES = ['Low', 'Medium', 'High', 'Urgent'];
export const CASE_STATUSES = ['Active', 'Pending', 'On Hold', 'Closed', 'Disposed'];
export const DEPARTMENTS = [
  'Litigation & Dispute Resolution',
  'Corporate & Commercial',
  'Real Estate & Conveyancing',
  'Banking & Finance',
  'Intellectual Property',
  'Family & Civil Law',
  'Compliance & Regulatory',
  'Administration & Operations',
];
