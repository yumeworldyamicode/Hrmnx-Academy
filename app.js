(() => {
  const menuButton = document.querySelector('.menu-toggle');
  const navigation = document.querySelector('#primary-nav');
  const cards = [...document.querySelectorAll('.area-card')];
  const searchStatus = document.querySelector('#search-status');

  if (menuButton && navigation) {
    menuButton.addEventListener('click', () => {
      const open = menuButton.getAttribute('aria-expanded') === 'true';
      menuButton.setAttribute('aria-expanded', String(!open));
      navigation.classList.toggle('open', !open);
      menuButton.textContent = open ? 'Contents' : 'Close';
    });
    navigation.querySelectorAll('a').forEach((link) => link.addEventListener('click', () => {
      menuButton.setAttribute('aria-expanded', 'false');
      navigation.classList.remove('open');
      menuButton.textContent = 'Contents';
    }));
  }

  const normalize = (value) => value.toLocaleLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').trim();
  const runSearch = (query) => {
    const term = normalize(query);
    let matches = 0;
    cards.forEach((card) => {
      const searchable = normalize([card.textContent, card.dataset.search || ''].join(' '));
      const match = !term || searchable.includes(term);
      card.hidden = !match;
      if (match) matches += 1;
    });
    if (searchStatus) {
      searchStatus.textContent = term
        ? (matches ? `${matches} area${matches === 1 ? '' : 's'} found.` : 'No matching knowledge areas were found. Try another search.')
        : '';
    }
  };

  document.querySelectorAll('#resource-search, #resource-search-secondary').forEach((form) => {
    const input = form.querySelector('input[type="search"]');
    if (!input) return;
    form.addEventListener('submit', (event) => {
      event.preventDefault();
      runSearch(input.value);
      const mainInput = document.querySelector('#search-input');
      const secondaryInput = document.querySelector('#search-secondary');
      if (mainInput) mainInput.value = input.value;
      if (secondaryInput) secondaryInput.value = input.value;
      document.querySelector('#discover')?.scrollIntoView({ behavior: 'smooth' });
    });
    input.addEventListener('search', () => runSearch(input.value));
    input.addEventListener('keydown', (event) => {
      if (event.key === 'Escape') {
        input.value = '';
        runSearch('');
      }
    });
  });

  const year = document.querySelector('#year');
  if (year) year.textContent = String(new Date().getFullYear());
})();