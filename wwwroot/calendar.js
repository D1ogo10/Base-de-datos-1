(() => {
  if (!('showPopover' in HTMLElement.prototype)) return;

  const todayInLima = new Intl.DateTimeFormat('sv-SE', { dateStyle: 'short', timeZone: 'America/Lima' });
  const fullDate = new Intl.DateTimeFormat('es-PE', { dateStyle: 'full', timeZone: 'UTC' });
  const monthName = new Intl.DateTimeFormat('es-PE', { month: 'long', year: 'numeric', timeZone: 'UTC' });
  const iso = (day) => day.toISOString().slice(0, 10);
  const parse = (value) => new Date(value + 'T00:00:00Z');
  const shift = (day, offset) => {
    const result = new Date(day);
    result.setUTCDate(result.getUTCDate() + offset);
    return result;
  };
  const monthStart = (day, offset = 0) => {
    const result = new Date(day);
    result.setUTCDate(1);
    result.setUTCMonth(result.getUTCMonth() + offset);
    return result;
  };

  for (const input of document.querySelectorAll('[data-calendar]')) {
    const panel = document.getElementById('calendar-template').content.firstElementChild.cloneNode(true);
    panel.id = input.id + '-calendar';
    panel.setAttribute('aria-label', 'Calendario de ' + input.labels[0].textContent.toLowerCase());

    const trigger = document.createElement('button');
    trigger.type = 'button';
    trigger.className = 'calendar-toggle';
    trigger.setAttribute('popovertarget', panel.id);
    trigger.setAttribute('aria-label', 'Abrir calendario de ' + input.labels[0].textContent.toLowerCase());
    const icon = document.createElement('i');
    icon.setAttribute('aria-hidden', 'true');
    trigger.append(icon);
    const control = document.createElement('div');
    control.className = 'date-control';
    input.before(control);
    control.append(input, trigger, panel);

    const days = panel.querySelector('.calendar-days');
    const month = panel.querySelector('.calendar-month');
    const previous = panel.querySelector('.calendar-prev');
    const next = panel.querySelector('.calendar-next');
    const todayButton = panel.querySelector('.calendar-today');
    let min;
    let max;
    let active;
    let today;

    function choose(value) {
      input.value = value;
      input.dispatchEvent(new Event('input', { bubbles: true }));
      input.dispatchEvent(new Event('change', { bubbles: true }));
      panel.hidePopover();
      trigger.focus();
    }

    function render(focusDay = false) {
      const first = monthStart(active);
      const following = monthStart(active, 1);
      const last = shift(following, -1);
      const date = iso(active);
      month.textContent = monthName.format(first);
      previous.disabled = first <= parse(min);
      next.disabled = last >= parse(max);
      todayButton.disabled = today < min || today > max;
      const cells = Array.from({ length: (first.getUTCDay() + 6) % 7 }, () => document.createElement('span'));

      for (let day = first; day <= last; day = shift(day, 1)) {
        const value = iso(day);
        const button = document.createElement('button');
        button.type = 'button';
        button.dataset.day = value;
        button.textContent = day.getUTCDate();
        button.setAttribute('aria-label', fullDate.format(day));
        button.setAttribute('aria-pressed', String(value === input.value));
        if (value === today) button.setAttribute('aria-current', 'date');
        button.tabIndex = value === date ? 0 : -1;
        button.disabled = value < min || value > max;
        cells.push(button);
      }
      days.replaceChildren(...cells);
      if (focusDay) days.querySelector('[tabindex="0"]')?.focus({ preventScroll: true });
    }

    function place() {
      if (!panel.matches(':popover-open')) return;
      const rect = control.getBoundingClientRect();
      const viewport = document.documentElement;
      const left = Math.max(8, Math.min(rect.left, viewport.clientWidth - panel.offsetWidth - 8));
      const below = viewport.clientHeight - rect.bottom - 6;
      const above = rect.top - 6;
      const top = below >= panel.offsetHeight || below >= above
        ? rect.bottom + 6
        : rect.top - panel.offsetHeight - 6;
      panel.style.left = left + 'px';
      panel.style.top = Math.max(8, Math.min(top, viewport.clientHeight - panel.offsetHeight - 8)) + 'px';
    }

    function navigate(offset, button) {
      const first = monthStart(active, offset);
      const last = shift(monthStart(first, 1), -1);
      const preferred = shift(first, Math.min(active.getUTCDate(), last.getUTCDate()) - 1);
      active = parse([min, iso(preferred), max].sort()[1]);
      render();
      place();
      if (button.disabled) days.querySelector('[tabindex="0"]')?.focus();
    }

    panel.addEventListener('beforetoggle', (event) => {
      if (event.newState !== 'open') return;
      min = input.min || '0001-01-01';
      max = input.max || '9999-12-31';
      today = todayInLima.format(new Date());
      active = parse([min, input.value || today, max].sort()[1]);
      render();
    });
    panel.addEventListener('toggle', (event) => {
      if (event.newState !== 'open') return;
      place();
      days.querySelector('[tabindex="0"]')?.focus({ preventScroll: true });
    });
    previous.addEventListener('click', () => navigate(-1, previous));
    next.addEventListener('click', () => navigate(1, next));
    todayButton.addEventListener('click', () => choose(today));
    days.addEventListener('click', (event) => {
      const button = event.target.closest('button[data-day]');
      if (button) choose(button.dataset.day);
    });
    days.addEventListener('keydown', (event) => {
      const offsets = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -7, ArrowDown: 7 };
      const offset = offsets[event.key];
      if (offset === undefined) return;
      event.preventDefault();
      const candidate = iso(shift(active, offset));
      if (candidate < min || candidate > max || candidate.length !== 10) return;
      active = parse(candidate);
      render(true);
      place();
    });
    input.closest('dialog')?.querySelector('.modal-body').addEventListener('scroll', place);
    window.addEventListener('scroll', place);
    window.addEventListener('resize', place);
  }
})();
