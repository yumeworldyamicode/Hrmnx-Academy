(() => {
  const menuButton = document.querySelector('.menu-toggle');
  const navigation = document.querySelector('.primary-nav');
  const searchForm = document.querySelector('#resource-search');
  const searchInput = document.querySelector('#search-input');
  const searchStatus = document.querySelector('#search-status');
  const searchHint = document.querySelector('#search-hint');
  const cards = [...document.querySelectorAll('.area-card')];

  if (menuButton && navigation) {
    menuButton.addEventListener('click', () => {
      const isOpen = menuButton.getAttribute('aria-expanded') === 'true';
      menuButton.setAttribute('aria-expanded', String(!isOpen));
      navigation.classList.toggle('open', !isOpen);
      menuButton.textContent = isOpen ? 'Menu' : 'Close';
    });

    navigation.querySelectorAll('a').forEach((link) => {
      link.addEventListener('click', () => {
        menuButton.setAttribute('aria-expanded', 'false');
        navigation.classList.remove('open');
        menuButton.textContent = 'Menu';
      });
    });
  }

  const normalize = (value) => value
    .toLocaleLowerCase()
    .normalize('NFD')
    .replace(/[\\u0300-\\u036f]/g, '')
    .trim();

  const runSearch = (query) => {
    const term = normalize(query);
    let matches = 0;

    cards.forEach((card) => {
      const searchable = normalize([
        card.textContent,
        card.dataset.search || ''
      ].join(' '));
      const match = !term || searchable.includes(term);
      card.hidden = !match;
      if (match) matches += 1;
    });

    if (searchStatus) {
      searchStatus.textContent = term
        ? (matches
          ? `${matches} knowledge area${matches === 1 ? '' : 's'} match “${query.trim()}”.`
          : `No knowledge areas match “${query.trim()}”. Try a broader term.`)
        : '';
    }

    if (searchHint) {
      searchHint.textContent = term
        ? 'Search across the six Academy knowledge areas'
        : 'Explore the Academy reference collection';
    }
  };

  if (searchForm && searchInput) {
    searchForm.addEventListener('submit', (event) => {
      event.preventDefault();
      runSearch(searchInput.value);
      document.querySelector('#discover')?.scrollIntoView({ behavior: 'smooth' });
    });

    searchInput.addEventListener('search', () => runSearch(searchInput.value));
    searchInput.addEventListener('keydown', (event) => {
      if (event.key === 'Escape') {
        searchInput.value = '';
        runSearch('');
      }
    });
  }

  const year = document.querySelector('#year');
  if (year) year.textContent = String(new Date().getFullYear());
})();