const get = (id) => document.getElementById(id);
const money = new Intl.NumberFormat('es-PE', { style: 'currency', currency: 'PEN' });
const number = new Intl.NumberFormat('es-PE');
const alphabet = new Intl.Collator('es-PE', { sensitivity: 'base', numeric: true });
const dateLabel = new Intl.DateTimeFormat('es-PE', { dateStyle: 'medium', timeZone: 'UTC' });
const utcLabel = new Intl.DateTimeFormat('es-PE', { dateStyle: 'medium', timeStyle: 'medium', timeZone: 'UTC' });
const lima = 'America/Lima';
const dayIso = new Intl.DateTimeFormat('sv-SE', { dateStyle: 'short', timeZone: lima });
const today = () => dayIso.format(new Date());
const displayDay = (day) => dateLabel.format(new Date(day + 'T00:00:00Z'));
const pageSize = 8;

const statuses = {
  registrado: ['Registrado', 'registered'],
  en_preparacion: ['En preparación', 'packing'],
  listo: ['Listo', 'ready'],
  cancelado: ['Cancelado', 'cancelled'],
  preparado: ['Preparado', 'packing'],
  despachado: ['Despachado', 'registered'],
  entregado: ['Entregado', 'ready']
};

let panel;
let online = false;
let refreshing = false;
let busy = false;
let page = 1;
let dispatch;
let currentDetail;
let detailRequest;
const toasts = new Map();

function text(selector, value, root = document) {
  root.querySelector(selector).textContent = value;
}

function dismissToast(id) {
  const toast = toasts.get(id);
  if (!toast) return;
  clearTimeout(toast.timer);
  toast.element.remove();
  toasts.delete(id);
}

function showToast(id, message, { modal, success = false } = {}) {
  dismissToast(id);
  const element = template('toast-template');
  const stack = modal ? modal.querySelector('.toast-stack') : get('page-toasts');
  const messageElement = element.querySelector('.toast-message');
  const toast = { element, timer: undefined };
  element.dataset.tone = success ? 'success' : 'error';
  messageElement.setAttribute('role', success ? 'status' : 'alert');
  element.querySelector('button').addEventListener('click', () => dismissToast(id));
  toasts.set(id, toast);
  stack.append(element);
  requestAnimationFrame(() => {
    messageElement.textContent = message;
  });

  if (success) {
    const pause = () => clearTimeout(toast.timer);
    const resume = () => {
      pause();
      if (toasts.get(id) === toast && !element.matches(':hover, :focus-within')) {
        toast.timer = setTimeout(() => dismissToast(id), 6000);
      }
    };
    element.addEventListener('pointerenter', pause);
    element.addEventListener('pointerleave', resume);
    element.addEventListener('focusin', pause);
    element.addEventListener('focusout', () => queueMicrotask(resume));
    resume();
  }
}

function make(tag, value, className) {
  const element = document.createElement(tag);
  if (className) element.className = className;
  element.textContent = value;
  return element;
}

function template(id) {
  return get(id).content.firstElementChild.cloneNode(true);
}

function badge(element, state) {
  const [label, tone] = statuses[state] ?? [state, ''];
  element.textContent = label;
  element.dataset.tone = tone;
}

function renderList(id, nodes, emptyLabel) {
  get(id).replaceChildren(...(nodes.length ? nodes : [make('li', emptyLabel, 'empty')]));
}

function makeGroup(label, cards) {
  const group = template('work-group-template');
  group.setAttribute('aria-label', label);
  text('h2', label, group);
  text('.count-chip', number.format(cards.length), group);
  group.querySelector('ul').replaceChildren(...cards);
  return group;
}

function searchable(value) {
  return String(value).normalize('NFD').replace(/\p{M}/gu, '').toLowerCase().trim();
}

function matches(query, ...fields) {
  const haystack = searchable(fields.join(' '));
  return searchable(query).split(/\s+/).every((token) => haystack.includes(token));
}

async function request(path, payload, signal) {
  let response;
  try {
    response = await fetch(path, {
      signal,
      ...(payload === undefined ? {} : {
        method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(payload)
      })
    });
  } catch (error) {
    if (error.name === 'AbortError') throw error;
    throw new Error('Se perdió la conexión con la aplicación local.');
  }
  if (!response.ok) {
    const error = await response.json().catch(() => ({}));
    throw new Error(error.detail || 'La aplicación no pudo procesar la solicitud.');
  }
  return response.json();
}

function setSelect(select, label, options) {
  select.replaceChildren(new Option(label, ''), ...options.map(({ id, nombre }) => new Option(nombre, id)));
}

function filterPeriod(scope) {
  const from = scope.querySelector('[data-from]');
  const to = scope.querySelector('[data-to]');
  const error = from.validity.badInput || to.validity.badInput
    ? 'Completa la fecha para aplicar el filtro.'
    : from.value && to.value && from.value > to.value
      ? 'La fecha desde debe ser anterior o igual a la fecha hasta.'
      : '';
  const message = scope.querySelector('[data-range-error]');
  message.textContent = error;
  message.hidden = !error;
  return { from: from.value, to: to.value, valid: !error };
}

function matchesPeriod(date, { from, to, valid }) {
  return valid && (!from || date >= from) && (!to || date <= to);
}

function readSort(scope) {
  return {
    field: scope.querySelector('[data-sort-field]').value,
    direction: scope.querySelector('[data-sort-direction]').value === 'asc' ? 1 : -1
  };
}

function sortItems(items, value, direction) {
  return [...items].sort((left, right) => {
    const first = value(left);
    const second = value(right);
    if (first == null) return second == null ? 0 : 1;
    if (second == null) return -1;
    const comparison = typeof first === 'number' ? first - second : alphabet.compare(first, second);
    return direction * comparison;
  });
}

function groupBy(items, key) {
  const groups = new Map();
  for (const item of items) {
    const name = key(item);
    if (!groups.has(name)) groups.set(name, []);
    groups.get(name).push(item);
  }
  return groups;
}

function makeGrid(cards) {
  const grid = make('ul', '', 'slip-grid');
  grid.replaceChildren(...cards);
  return grid;
}

function updateFilterControls(scope) {
  const active = [...scope.querySelectorAll('[data-filter]')]
    .filter((control) => control.value.trim() || control.validity.badInput);
  const extra = active.filter((control) => control.closest('.list-panel')).length;
  const count = scope.querySelector('[data-active-filters]');
  count.textContent = extra;
  count.hidden = extra === 0;
  scope.querySelector('[data-clear-filters]').hidden = active.length === 0;
}

function clearFilters(scope) {
  for (const control of scope.querySelectorAll('[data-filter]')) control.value = '';
  updateFilterControls(scope);
}

function wireListControls(scope, render) {
  const buttons = [...scope.querySelectorAll('[data-list-panel]')];
  for (const button of buttons) {
    button.addEventListener('click', () => {
      const open = button.getAttribute('aria-expanded') === 'false';
      for (const control of buttons) {
        const expanded = control === button && open;
        control.setAttribute('aria-expanded', String(expanded));
        get(control.getAttribute('aria-controls')).hidden = !expanded;
      }
    });
  }
  scope.addEventListener('input', (event) => {
    if (event.target.matches('[data-filter]')) {
      updateFilterControls(scope);
      render();
    } else if (event.target.matches('[data-sort-field], [data-sort-direction]')) {
      render();
    }
  });
  scope.querySelector('[data-clear-filters]').addEventListener('click', () => {
    clearFilters(scope);
    render();
    scope.querySelector('input[type="search"]').focus();
  });
}

function makeOrder(pedido, showDate = false) {
  const item = template('order-template');
  const shipment = pedido.idEnvio === null
    ? 'Sin envío'
    : `Envío #${pedido.idEnvio} · ${statuses[pedido.estadoEnvio]?.[0] ?? pedido.estadoEnvio}`;
  const total = money.format(pedido.total);
  text('[data-client]', pedido.cliente, item);
  text('[data-number]', `Pedido #${pedido.id}`, item);
  text('[data-shipment]', shipment, item);
  text('[data-total]', total, item);
  if (showDate) {
    const date = item.querySelector('[data-order-date]');
    date.dateTime = pedido.fecha;
    date.textContent = displayDay(pedido.fecha);
    date.hidden = false;
  }
  const state = item.querySelector('[data-status]');
  badge(state, pedido.estado);
  const button = item.querySelector('button');
  button.setAttribute('aria-label', `Ver pedido #${pedido.id} de ${pedido.cliente}. ${state.textContent}. ${shipment}. Total ${total}.`);
  button.addEventListener('click', () => openDetail(pedido.id));
  return item;
}

function renderOrders() {
  const scope = get('order-filters');
  const filter = get('filter-orders').value;
  const query = get('search-orders').value;
  const shipment = get('order-shipment-filter').value;
  const period = filterPeriod(scope);
  const { field, direction } = readSort(scope);
  const records = panel?.pedidos.filter((pedido) =>
    (!filter || pedido.estado === filter) && (!shipment || (pedido.estadoEnvio ?? 'none') === shipment) &&
    matchesPeriod(pedido.fecha, period) && matches(query, '#' + pedido.id, pedido.cliente)) ?? [];
  const sorted = sortItems(records, (order) => order[field], direction);
  const pages = Math.max(1, Math.ceil(sorted.length / pageSize));
  page = Math.min(page, pages);
  const start = (page - 1) * pageSize;
  const visible = sorted.slice(start, start + pageSize);
  const groups = field === 'fecha'
    ? [...groupBy(visible, (order) => order.fecha)]
      .map(([date, orders]) => makeGroup(displayDay(date), orders.map((order) => makeOrder(order))))
    : visible.length ? [makeGrid(visible.map((order) => makeOrder(order, true)))] : [];
  const emptyLabel = panel ? 'No hay pedidos para estos filtros.' : 'Aún no se pudo cargar el registro.';
  get('order-list').replaceChildren(...(groups.length ? groups : [make('p', emptyLabel, 'sheet empty')]));
  const countLabel = query || filter || shipment || period.from || period.to
    ? `${records.length} de ${panel?.pedidos.length ?? 0} pedidos recientes`
    : `${records.length} pedidos recientes`;
  text('#order-count', panel ? countLabel : 'Pedidos no disponibles');
  get('pager').hidden = pages <= 1;
  get('previous-page').disabled = page <= 1;
  get('next-page').disabled = page >= pages;
  text('#page-count', `Página ${page} de ${pages}`);
}

function shipmentDeadline(envio, now) {
  if (envio.fechaEstimada < now) return 'overdue';
  return envio.fechaEstimada === now ? 'today' : 'upcoming';
}

const deadlines = {
  today: ['Entrega hoy', 'registered'],
  upcoming: ['Próximas entregas', 'ready'],
  overdue: ['Vencidos', 'cancelled']
};

function makeShipment(envio, deadline = '') {
  const item = template('dispatch-template');
  text('[data-number]', `Envío #${envio.id}`, item);
  text('[data-client]', envio.cliente, item);
  text('[data-carrier]', envio.transportista, item);
  const date = item.querySelector('[data-date]');
  text('[data-order]', `Pedido #${envio.idPedido}`, item);
  if (deadline) {
    const status = item.querySelector('[data-deadline]');
    const [label, tone] = deadlines[deadline];
    status.textContent = label;
    status.dataset.tone = tone;
    status.hidden = false;
  }
  date.dateTime = envio.fechaEstimada;
  date.textContent = displayDay(envio.fechaEstimada);
  const button = item.querySelector('[data-dispatch]');
  button.disabled = !online;
  button.setAttribute('aria-label', `Despachar envío #${envio.id}`);
  button.addEventListener('click', () => openDispatch(envio));
  return item;
}

function renderShipments() {
  const scope = get('dispatch-filters');
  const now = today();
  const shipments = panel?.envios ?? [];
  const query = get('search-dispatch').value;
  const filter = get('filter-dispatch').value;
  const carrier = get('dispatch-carrier-filter').value;
  const period = filterPeriod(scope);
  const { field, direction } = readSort(scope);
  const filtered = shipments.filter((envio) => (!filter || shipmentDeadline(envio, now) === filter) &&
    (!carrier || envio.transportista === carrier) && matchesPeriod(envio.fechaEstimada, period) &&
    matches(query, `Envío #${envio.id}`, `Pedido #${envio.idPedido}`, envio.cliente, envio.transportista));
  text('#dispatch-count', panel ? `${filtered.length} de ${shipments.length} envíos preparados` : 'Envíos no disponibles');
  const rank = Object.keys(deadlines);
  const sorted = sortItems(filtered, (envio) => field === 'prioridad'
    ? `${rank.indexOf(shipmentDeadline(envio, now))}:${envio.fechaEstimada}`
    : envio[field], direction);
  const groups = [];
  if (field === 'prioridad' || field === 'fechaEstimada') {
    for (const [key, batch] of groupBy(sorted, (envio) => shipmentDeadline(envio, now))) {
      const [label, tone] = deadlines[key];
      const group = makeGroup(label, batch.map((envio) => makeShipment(envio)));
      group.dataset.tone = tone;
      groups.push(group);
    }
  } else if (sorted.length) {
    groups.push(makeGrid(sorted.map((envio) => makeShipment(envio, shipmentDeadline(envio, now)))));
  }
  get('dispatch-list').replaceChildren(...(groups.length ? groups : [make('p', 'No hay envíos para estos filtros.', 'sheet empty')]));
}

function makeAuditStep(state, timestamp) {
  const item = template('audit-event-template');
  badge(item.querySelector('[data-state]'), state);
  const date = item.querySelector('time');
  if (timestamp) {
    date.dateTime = timestamp;
    date.textContent = utcLabel.format(new Date(timestamp));
  } else {
    date.hidden = true;
    item.querySelector('.audit-date-missing').hidden = false;
    item.classList.add('audit-event-inferred');
  }
  return item;
}

function renderAudit() {
  const scope = get('audit-filters');
  const query = get('search-audit').value;
  const state = get('filter-audit').value;
  const period = filterPeriod(scope);
  const { field, direction } = readSort(scope);
  const orders = new Map((panel?.pedidos ?? []).filter((order) => order.idEnvio !== null)
    .map((order) => [order.idEnvio, order.id]));
  const grouped = groupBy(panel?.auditoria ?? [], (event) => event.idEnvio);
  const entries = [];
  let eventCount = 0;
  for (const [id, events] of grouped) {
    const shipmentLabel = `Envío #${id}`;
    const orderId = orders.get(id);
    const orderLabel = orderId === undefined ? '' : `Pedido #${orderId}`;
    if (!events.some((event) => (!state || event.nuevo === state) && matchesPeriod(event.fechaUtc.slice(0, 10), period) &&
      matches(query, shipmentLabel, orderLabel, event.anterior, event.nuevo))) continue;

    const group = template('audit-template');
    text('[data-number]', orderLabel || shipmentLabel, group);
    if (orderLabel) {
      const shipment = group.querySelector('[data-shipment]');
      shipment.textContent = shipmentLabel;
      shipment.hidden = false;
    }
    text('[data-count]', events.length === 1 ? '1 evento' : `${events.length} eventos`, group);
    const steps = events.map((event) => makeAuditStep(event.nuevo, event.fechaUtc));
    const initialState = events.at(-1).anterior;
    if (initialState !== 'sin_estado') steps.push(makeAuditStep(initialState, null));
    group.querySelector('ol').replaceChildren(...steps);
    entries.push({ group, fecha: Date.parse(events[0].fechaUtc), idEnvio: id, idPedido: orderId, cantidad: events.length });
    eventCount += events.length;
  }
  const shipmentCount = entries.length === 1 ? '1 envío' : `${entries.length} envíos`;
  const changeCount = eventCount === 1 ? '1 evento' : `${eventCount} eventos`;
  text('#audit-count', panel ? `${shipmentCount} · ${changeCount}` : 'Auditoría no disponible');
  const cards = sortItems(entries, (entry) => entry[field], direction).map((entry) => entry.group);
  renderList('audit-list', cards, 'No hay cambios para esta búsqueda.');
}

function renderPanel() {
  renderOrders();
  renderShipments();
  renderAudit();
  get('new-order').disabled = !online || !panel?.clientes.length || !panel?.productos.length;
}

async function refreshPanel() {
  if (refreshing) return;
  refreshing = true;
  get('refresh').disabled = true;
  try {
    panel = await request('/api/panel');
    online = true;
    const carrierFilter = get('dispatch-carrier-filter');
    const selectedCarrier = carrierFilter.value;
    const names = new Set(panel.transportistas.map((carrier) => carrier.nombre));
    setSelect(carrierFilter, 'Todos los transportistas', [...names].map((nombre) => ({ id: nombre, nombre })));
    carrierFilter.value = names.has(selectedCarrier) ? selectedCarrier : '';
    updateFilterControls(get('dispatch-filters'));
    dismissToast('connection-error');
  } catch (error) {
    online = false;
    showToast('connection-error', error.message);
  } finally {
    refreshing = false;
    get('refresh').disabled = false;
    renderPanel();
  }
}

function showSection() {
  const sections = ['pedidos', 'despachos', 'auditoria'];
  const requested = location.hash.slice(1);
  const active = sections.includes(requested) ? requested : 'pedidos';
  for (const section of sections) {
    get(section).hidden = section !== active;
    const link = document.querySelector(`nav a[href="#${section}"]`);
    if (section === active) link.setAttribute('aria-current', 'page');
    else link.removeAttribute('aria-current');
  }
}

function closeModal(modal) {
  if (busy) return;
  modal.close();
}

async function mutate(form, errorId, work, afterSave) {
  if (busy) return;
  const modal = form.closest('dialog');
  dismissToast(errorId);
  if (!online) {
    showToast(errorId, 'La base de datos no está disponible. Actualiza los datos e inténtalo de nuevo.', { modal });
    return;
  }
  busy = true;
  const controls = [...form.elements].filter((control) => !control.disabled);
  for (const control of controls) control.disabled = true;
  modal.setAttribute('aria-busy', 'true');
  let saved;
  try {
    saved = await work();
  } catch (error) {
    showToast(errorId, error.message, { modal });
    return;
  } finally {
    busy = false;
    for (const control of controls) control.disabled = false;
    modal.removeAttribute('aria-busy');
  }
  modal.close();
  afterSave(saved);
  await refreshPanel();
}

const orderRows = get('order-rows');

function updateEstimate() {
  const rows = [...orderRows.children];
  const cents = rows.reduce((total, row) => {
    const quantity = row.querySelector('[name=quantity]').valueAsNumber || 0;
    const price = row.querySelector('[name=price]').valueAsNumber || 0;
    return total + quantity * Math.round(price * 100);
  }, 0);
  text('#estimate', money.format(cents / 100));
  get('add-row').disabled = rows.length >= 32767;
  for (const row of rows) row.querySelector('.remove').disabled = rows.length === 1;
}

function addRow(focus = false) {
  const row = template('order-row');
  const select = row.querySelector('select');
  setSelect(select, 'Selecciona un producto', panel.productos);
  row.querySelector('.remove').addEventListener('click', () => {
    (row.previousElementSibling || row.nextElementSibling).querySelector('select').focus();
    row.remove();
    updateEstimate();
  });
  orderRows.append(row);
  updateEstimate();
  if (focus) select.focus();
}

function openOrder() {
  if (!online) return;
  setSelect(get('customer'), 'Selecciona un cliente', panel.clientes);
  get('order-date').value = today();
  orderRows.replaceChildren();
  addRow();
  get('order-modal').showModal();
}

function openDispatch(envio) {
  if (!online) return;
  dispatch = envio;
  const input = get('dispatch-date');
  input.min = envio.fechaPedido;
  input.max = envio.fechaEstimada;
  input.value = [input.min, today(), input.max].sort()[1];
  text('#dispatch-id', `ENV #${envio.id} · Pedido #${envio.idPedido}`);
  text('#dispatch-client', envio.cliente);
  text('#dispatch-carrier', envio.transportista);
  text('#date-window', `Fechas permitidas del ${displayDay(input.min)} al ${displayDay(input.max)}.`);
  get('dispatch-modal').showModal();
}

function renderDetail(data) {
  const { pedido, transportista, fechaEstimada, fechaDespacho, lineas } = data;
  text('#detail-heading', `Pedido #${pedido.id}`);
  text('#detail-customer', pedido.cliente);
  text('#detail-date', displayDay(pedido.fecha));
  badge(get('detail-state'), pedido.estado);
  text('#detail-total', money.format(pedido.total));
  const items = lineas.map((line) => {
    const li = make('li', '');
    const description = make('div', '');
    description.append(make('strong', line.producto), make('small', `${line.cantidad} × ${money.format(line.precio)}`));
    li.append(description, make('strong', money.format(line.cantidad * line.precio)));
    return li;
  });
  renderList('detail-lines', items, 'El pedido no tiene líneas.');
  const summary = get('detail-shipment');
  summary.hidden = pedido.idEnvio === null;
  if (pedido.idEnvio !== null) {
    const parts = [`Envío #${pedido.idEnvio}`, statuses[pedido.estadoEnvio]?.[0], transportista,
      fechaEstimada && `Entrega estimada ${displayDay(fechaEstimada)}`, fechaDespacho && `Despachado el ${displayDay(fechaDespacho)}`];
    summary.textContent = parts.filter(Boolean).join(' · ');
  }
  const canPrepare = online && panel.transportistas.length && pedido.idEnvio === null &&
    pedido.estado !== 'cancelado' && lineas.length > 0;
  get('prepare-form').hidden = !canPrepare;
  if (canPrepare) {
    setSelect(get('prepare-carrier'), 'Selecciona un transportista', panel.transportistas);
    const input = get('prepare-date');
    const date = new Date(today() + 'T00:00:00Z');
    date.setUTCDate(date.getUTCDate() + 3);
    input.min = pedido.fecha;
    input.value = [pedido.fecha, date.toISOString().slice(0, 10)].sort()[1];
  }
  get('detail-content').hidden = false;
}

async function openDetail(id) {
  detailRequest?.abort();
  const controller = new AbortController();
  detailRequest = controller;
  const modal = get('detail-modal');
  get('detail-content').hidden = true;
  get('detail-loading').hidden = false;
  text('#detail-heading', `Pedido #${id}`);
  modal.showModal();
  try {
    const result = await request('/api/pedidos/' + id, undefined, controller.signal);
    if (controller.signal.aborted) return;
    currentDetail = result;
    renderDetail(result);
  } catch (error) {
    if (error.name !== 'AbortError') showToast('detail-error', error.message, { modal });
  } finally {
    if (detailRequest === controller) get('detail-loading').hidden = true;
  }
}

for (const modal of document.querySelectorAll('dialog')) {
  modal.addEventListener('close', () => {
    for (const [id, toast] of toasts) {
      if (modal.contains(toast.element)) dismissToast(id);
    }
  });
  for (const button of modal.querySelectorAll('[data-close]')) {
    button.addEventListener('click', () => closeModal(modal));
  }
  modal.addEventListener('cancel', (event) => {
    if (busy) event.preventDefault();
  });
}
get('detail-modal').addEventListener('close', () => detailRequest?.abort());

get('refresh').addEventListener('click', refreshPanel);
get('new-order').addEventListener('click', openOrder);
get('add-row').addEventListener('click', () => addRow(true));
orderRows.addEventListener('input', updateEstimate);
wireListControls(get('dispatch-filters'), renderShipments);
wireListControls(get('audit-filters'), renderAudit);
wireListControls(get('order-filters'), () => {
  page = 1;
  renderOrders();
});
get('previous-page').addEventListener('click', () => { page--; renderOrders(); });
get('next-page').addEventListener('click', () => { page++; renderOrders(); });
window.addEventListener('hashchange', showSection);

get('order-form').addEventListener('submit', (event) => {
  event.preventDefault();
  const order = {
    idCliente: Number(get('customer').value),
    fechaPedido: get('order-date').value,
    lineas: [...orderRows.children].map((row) => ({
      idProducto: Number(row.querySelector('select').value),
      cantidad: row.querySelector('[name=quantity]').valueAsNumber,
      precioUnitario: row.querySelector('[name=price]').valueAsNumber
    }))
  };
  mutate(event.currentTarget, 'order-error', () => request('/api/pedidos', order), (saved) => {
    const total = saved.total === null ? 'El total no está disponible.' : `Total en SQL Server: ${money.format(saved.total)}.`;
    showToast('activity', `Pedido #${saved.idPedido} registrado. ${total}`, { success: true });
    clearFilters(get('order-filters'));
    page = 1;
  });
});

get('dispatch-form').addEventListener('submit', (event) => {
  event.preventDefault();
  const payload = { idEnvio: dispatch.id, fechaDespacho: get('dispatch-date').value };
  mutate(event.currentTarget, 'dispatch-error', () => request('/api/despachos', payload), (saved) =>
    showToast('activity', `Envío #${saved.idEnvio} despachado el ${displayDay(saved.fechaConfirmada)}. El cambio está en Auditoría.`, { success: true }));
});

get('prepare-form').addEventListener('submit', (event) => {
  event.preventDefault();
  const payload = { idTransportista: Number(get('prepare-carrier').value), fechaEstimada: get('prepare-date').value };
  mutate(event.currentTarget, 'prepare-error', () => request(`/api/pedidos/${currentDetail.pedido.id}/envio`, payload), (saved) =>
    showToast('activity', `Envío #${saved.idEnvio} preparado. Ya aparece en la cola de despachos.`, { success: true }));
});

showSection();
refreshPanel();
