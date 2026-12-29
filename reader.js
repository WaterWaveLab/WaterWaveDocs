// Dr. Denys Dutykh (WaterWaveLab, https://waterwavelab.org)
//
// Helps a reader of the libraries: on the home page, under /docs/ and in the pages of every library,
// which carry a copy of this file under the name reader.js. It searches in the browser, copies a
// program, gives the address of a section and marks the section being read. The words to search
// stand in search.js beside the pages of a library and are fetched when a search begins. Every page
// is complete without this script.
(() => {
  const make = (tag, name, text = '') => {
    const element = document.createElement(tag);
    if (name) element.className = name;
    element.textContent = text;
    return element;
  };

  // Programs ------------------------------------------------------------------------------------

  // A copied session loses its prompts and its answers, a copied example its printed output.
  function program(text) {
    if (!text.startsWith('julia> ')) return text.split(/\n+# output\n/)[0].trim();
    const raw = text.split('\n');
    const lines = [];
    let typed = false;
    for (let i = 0; i < raw.length; i += 1) {
      const line = raw[i];
      if (line.startsWith('julia> ') || (typed && line.startsWith('       '))) {
        typed = true;
        lines.push(line.slice(7));
      } else if (typed && line === '' && raw.slice(i + 1).find((l) => l !== '')?.startsWith('       ')) {
        lines.push('');
      } else {
        typed = false;
      }
    }
    return lines.join('\n').trim();
  }

  for (const block of document.querySelectorAll('.install pre, main pre:is([class^="julia"], .bibtex)')) {
    const button = make('button', 'copy', 'Copy');
    button.type = 'button';
    button.addEventListener('click', async () => {
      try {
        await navigator.clipboard.writeText(program(block.textContent));
        button.textContent = 'Copied';
      } catch {
        getSelection().selectAllChildren(block); // the reader copies the selected lines by hand
      }
      setTimeout(() => { button.textContent = 'Copy'; }, 2000);
    });
    let box = block.closest('.install');
    if (!box) {
      box = make('div', 'program');
      block.replaceWith(box);
      box.append(block);
    }
    box.append(button);
  }

  // Animations ----------------------------------------------------------------------------------

  // Every animation carries a synchronized static key-frame vector figure (data-still). Readers
  // can toggle between the looping animation and the static frames, and reduced-motion preferences
  // start on the static frames until the reader chooses to play.
  const reducedMotion = window.matchMedia?.('(prefers-reduced-motion: reduce)')?.matches ?? false;
  for (const link of document.querySelectorAll('main a.animation[data-still]')) {
    const img = link.querySelector('img');
    const stillSrc = link.dataset.still;
    const gifSrc = img?.getAttribute('src');
    if (!img || !stillSrc || !gifSrc) continue;
    const box = make('div', 'animation-box');
    const button = make('button', 'animation-toggle');
    button.type = 'button';
    let paused = reducedMotion;
    const sync = () => {
      img.setAttribute('src', paused ? stillSrc : gifSrc);
      link.setAttribute('href', paused ? stillSrc : gifSrc);
      button.textContent = paused ? 'Play animation' : 'Static frames';
      button.setAttribute('aria-pressed', paused ? 'true' : 'false');
    };
    button.addEventListener('click', () => {
      paused = !paused;
      sync();
    });
    sync();
    link.replaceWith(box);
    box.append(link, button);
  }

  // Sections ------------------------------------------------------------------------------------

  const library = document.body.dataset.library; // the name of the library on one of its own pages
  const contents = document.getElementById('contents');
  const opens = 'popover' in HTMLElement.prototype;
  if (library) {
    for (const title of document.querySelectorAll('main :is(h2, h3)[id]')) {
      const link = make('a', 'here', '#');
      link.href = `#${title.id}`;
      link.setAttribute('aria-label', 'Address of this section');
      title.append(link);
    }
  }
  if (contents) {
    const links = [...contents.querySelectorAll('a[href^="#"]')];
    const titles = links.map((link) => document.getElementById(decodeURIComponent(link.hash.slice(1))));
    let waiting = false;
    const follow = () => {
      waiting = false;
      const at = titles.findLastIndex((title) => title && title.getBoundingClientRect().top < 160);
      links.forEach((link, i) => link.classList.toggle('is-read', i === at));
    };
    window.addEventListener('scroll', () => {
      if (!waiting) requestAnimationFrame(follow);
      waiting = true;
    }, { passive: true });
    follow();
    contents.addEventListener('click', (event) => {
      if (opens && event.target.closest('a') && contents.matches(':popover-open')) contents.hidePopover();
    });
  }

  // Search --------------------------------------------------------------------------------------

  const field = document.getElementById('find');
  if (!field) return;
  const LONGEST = 30; // sections shown for one question
  const panel = document.getElementById('search'); // on the page of a library
  const shelf = document.getElementById('shelf'); // under /docs/
  const found = document.querySelector('.found');
  const names = library ? [library] : [...shelf.querySelectorAll('.library')].map((one) => one.id);
  let sections = [];
  let loading;

  // Small letters without accents, each in the place of its original.
  const VARIANTS = { ϕ: 'φ', ϵ: 'ε', ϑ: 'θ', ϰ: 'κ', ϱ: 'ρ', ς: 'σ' };
  const fold = (text) => text.toLowerCase().replace(/[^\0-\x7f]/gu, (c) => {
    if (VARIANTS[c]) return VARIANTS[c];
    const plain = c.normalize('NFD').replace(/\p{M}/gu, '');
    return plain.length === c.length ? plain : c;
  });

  // A library whose words cannot be read is left out.
  const fetchWords = (name) => new Promise((done) => {
    const script = make('script');
    script.src = library ? 'search.js' : `/docs/${name}/search.js`;
    script.onload = done;
    script.onerror = done;
    document.head.append(script);
  });

  function load() {
    loading ??= Promise.all(names.map(fetchWords)).then(() => {
      sections = names.flatMap((name) => (window.waterWaveSearch?.[name] ?? []).map(
        ([address, title, page, text]) => ({
          href: library ? address : `/docs/${name}/${address}`,
          where: [library ? '' : name, page === title ? '' : page].filter(Boolean).join(' · '),
          title,
          text,
          words: { title: fold(title), page: fold(`${name} ${page}`), text: fold(text) },
          // A page that explains stands before the name of a function and before a list of references.
          worth: page === title ? 1.2 : /#(?:bibliography$|\w+\.)/.test(address) ? 0.7 : 1,
        }),
      ));
    });
    return loading;
  }

  // The words of a question. A hyphen parts two words, since the pages print Runge–Kutta with a longer
  // dash, and the marks around a word do not count. The small words are left out when others remain.
  const SMALL = new Set(('a an and any are as at be by can do does doesn don for from get getting have how i in is isn it its many me much my '
    + 'need of on or our own should that the there this to we what when where which why will with you your').split(' '));
  function telling(asked) {
    const all = fold(asked).replace(/['’](?:[dmst]|ll|re|ve)(?!\p{L})/gu, '').match(/\d+(?:\.\d+)+|[\p{L}\p{N}_]+/gu) ?? [];
    const kept = all.filter((word) => !SMALL.has(word));
    return [...new Set(kept.length > 0 ? kept : all)];
  }

  // The beginning that the forms of a word share, so that choosing finds choose, stopped stop, and
  // energies energy.
  const root = (word) => word
    .replace(/^(.{2,}([bdfgkmnprt]))\2(?:ed|ings?)$/, '$1')
    .replace(/^(.{4,}l)l(?:ed|ings?)$/, '$1')
    .replace(/(?:ations?|ings?|ies|e[ds]?|y|s)$/, (end, at) => (at > 3 ? '' : at === 3 ? end.replace(/s$/, '') : end));

  // A word in its other spelling, British or American, and a Greek letter for its name.
  const PAIRS = [['licenc', 'licens'], ['centr', 'center'], ['metre', 'meter'], ['colour', 'color'], ['behaviour', 'behavior'],
    ['neighbour', 'neighbor'], ['schrodinger', 'schroedinger']];
  const GREEK = ('alpha beta gamma delta epsilon zeta eta theta iota kappa lambda mu nu xi omicron pi rho - sigma tau upsilon phi '
    + 'chi psi omega').split(' ');
  function twin(word) {
    if (GREEK.includes(word)) return String.fromCharCode(0x3b1 + GREEK.indexOf(word));
    const pair = PAIRS.find((two) => two.some((one) => word.startsWith(one)));
    if (pair) return pair.find((one) => !word.startsWith(one));
    return word.replace(/^(.{4,}[iy])([sz])(?=[aei]|$)/, (all, start, letter) => start + (letter === 's' ? 'z' : 's'));
  }

  // The next place of a word. One or two letters count only where a word begins.
  const begins = (text, at) => at === 0 || !/[\p{L}\p{N}]/u.test(text[at - 1]);
  function place(text, word, from = 0) {
    let at = text.indexOf(word, from);
    while (word.length < 3 && at > 0 && !begins(text, at)) at = text.indexOf(word, at + 1);
    return at;
  }

  // How often a text holds a word. Another form of the word counts a little less than the word itself,
  // and the inside of a longer word a third.
  function often(text, word) {
    const form = root(word);
    let sum = 0;
    for (let at = place(text, form); at >= 0; at = place(text, form, at + 1)) {
      const whole = text.startsWith(word, at) && !/[\p{L}\p{N}]/u.test(text[at + word.length] ?? '');
      if (begins(text, at)) sum += whole ? 1 : 0.8;
      else sum += 1 / 3;
    }
    return sum;
  }

  // The answers to a question, the best first, the words to mark in them, the most telling first,
  // and the words that no section holds. A word of a title counts most, one of the text by how often
  // it stands there, one of the title of the page a little. A rare word tells more than a common one,
  // up to a limit, since a word that stands on one page alone may stand there by chance. A section
  // answers when it holds at least a fifth of what the words of the question tell.
  function answer(asked) {
    const own = telling(asked);
    const bare = (title) => title.replace(/\.jl$/, '');
    // Who asks only how to start has a library to install first.
    const more = own.every((word) => /^(start(ed|ing)?|begin)$/.test(word)) ? ['install'] : [];
    const words = [...own, ...more].map((typed) => {
      const forms = [...new Set([typed, twin(typed)])];
      const count = (text) => forms.reduce((sum, form) => sum + often(text, form), 0);
      const held = sections.map(({ words: { title, page, text } }) => {
        const times = count(text);
        return 9 * Math.min(1, count(title)) + 3 * (times / (times + 2)) + Math.min(1, count(page));
      });
      const share = held.filter(Boolean).length / held.length;
      return { typed, forms, held, weight: share && Math.log(1 + 1 / (share + 0.02)) ** 2 };
    }).sort((a, b) => b.weight - a.weight);
    const whole = words.reduce((sum, { typed, weight }) => sum + (own.includes(typed) ? weight : 0), 0) || 1;
    const list = sections.map((section, i) => {
      const here = words.filter(({ held }) => held[i] > 0);
      const sum = here.reduce((all, { held, weight }) => all + weight * held[i], 0);
      const part = here.reduce((all, { weight }) => all + weight, 0) / whole;
      return part < 0.2 ? [0] : [sum * part * section.worth * (bare(section.words.title) === bare(fold(asked)) ? 2 : 1), section];
    });
    return {
      answers: list.filter(([sum]) => sum > 0).sort((a, b) => b[0] - a[0]).map(([, section]) => section),
      question: words.flatMap(({ forms }) => forms.map(root)),
      lost: words.filter(({ typed, weight }) => weight === 0 && own.includes(typed)).map(({ typed }) => typed),
    };
  }

  // The words around the most telling word of the question, with every word of the question marked.
  function extract({ text, words }, question) {
    const first = Math.max(0, question.map((word) => place(words.text, word)).find((at) => at >= 0) ?? 0);
    let from = first < 70 ? 0 : words.text.indexOf(' ', first - 70) + 1;
    if (from > first) from = first;
    let to = Math.min(text.length, from + 190);
    if (to < text.length) to = Math.max(first + 1, text.lastIndexOf(' ', to));
    const line = make('span', 'extract');
    if (from > 0) line.append('… ');
    for (let at = from; at < to;) {
      const word = question.find((one) => words.text.startsWith(one, at) && place(words.text, one, at) === at);
      let next = word ? at + word.length
        : Math.min(to, ...question.map((one) => place(words.text, one, at)).filter((i) => i > at));
      while (word && /[\p{Ll}\p{N}]/u.test(text[next] ?? '')) next += 1;
      line.append(word ? make('mark', '', text.slice(at, next)) : text.slice(at, next));
      at = next;
    }
    if (to < text.length) line.append(' …');
    return line;
  }

  function item(section, question) {
    const link = make('a');
    link.href = section.href;
    link.append(make('b', '', section.title));
    if (section.where) link.append(' ', make('span', 'where', section.where));
    link.append(extract(section, question));
    const line = make('li');
    line.append(link);
    return line;
  }

  async function search() {
    const asked = field.value.trim();
    const empty = telling(asked).length === 0;
    if (shelf) shelf.hidden = !empty;
    found.hidden = empty;
    // Under /docs/ the address keeps the question, for the way back and for a friend.
    if (found.dataset.address) history.replaceState(null, '', asked ? `?q=${encodeURIComponent(asked)}` : location.pathname);
    const wider = found.querySelector('.wider a');
    if (wider) wider.search = `?q=${encodeURIComponent(asked)}`;
    if (empty) return;
    await load();
    if (field.value.trim() !== asked) return; // the reader has typed on
    const { answers, question, lost } = answer(asked);
    let count = answers.length === 1 ? 'One section' : `${answers.length} sections`;
    if (answers.length > LONGEST) count = `The first ${LONGEST} of ${answers.length} sections`;
    if (lost.length > 0) {
      count = `No section holds ${lost.map((word) => `“${word}”`).join(' or ')}. `
        + (answers.length > 0 ? 'The other words lead here.' : 'Try another word, or the beginning of one.');
    }
    found.querySelector('.count').textContent = count;
    found.querySelector('.results').replaceChildren(...answers.slice(0, LONGEST).map((section) => item(section, question)));
    // On a low screen, such as that of a phone above its keyboard, the field moves up to show an answer.
    const { offsetTop, height } = window.visualViewport;
    if (shelf && offsetTop + height - found.getBoundingClientRect().top < 220) field.closest('.find').scrollIntoView();
  }

  field.closest('.find').hidden = false;
  for (const button of document.querySelectorAll('[popovertarget="search"]')) button.hidden = !opens;
  field.addEventListener('focus', load, { once: true });
  field.addEventListener('input', search);
  found.addEventListener('click', (event) => {
    if (library && event.target.closest('.results a')) panel.hidePopover();
  });

  // The key / leads to the field, Enter to the first answer, the arrows through the answers.
  document.addEventListener('keydown', (event) => {
    if (event.ctrlKey || event.metaKey || event.altKey) return;
    const links = [...found.querySelectorAll('.results a')];
    const here = document.activeElement;
    const at = links.indexOf(here);
    if (event.key === '/' && here !== field) {
      if (library && opens) panel.showPopover();
      field.focus();
      field.select();
    } else if (event.key === 'Enter' && here === field) links[0]?.click();
    else if (event.key === 'ArrowDown' && (at >= 0 || here === field)) links[at + 1]?.focus();
    else if (event.key === 'ArrowUp' && at >= 0) (links[at - 1] ?? field).focus();
    else if (event.key === 'Escape' && !library && (at >= 0 || here === field)) {
      field.value = '';
      field.focus();
      search();
    } else return;
    event.preventDefault();
  });

  if (library) return;
  const asked = new URLSearchParams(location.search).get('q');
  if (asked) {
    field.value = asked;
    search();
  }
  const bar = document.getElementById('top');
  const move = () => bar.classList.toggle('is-moved', window.scrollY > 24);
  window.addEventListener('scroll', move, { passive: true });
  move();
})();
