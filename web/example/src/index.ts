import { type EmbedSystemHandle, embedSystem } from '@wesurvey/web-sdk';

import './index.css';

const rootEl = document.querySelector('#root');
if (rootEl) {
  rootEl.innerHTML = `
    <div class="content">
      <div class="header">
        <h1>WeSurvey Web SDK example</h1>
        <div class="controls">
          <input id="url-input" type="url" placeholder="https://example.com/s2/{sid}/{hash}/" />
          <button id="embed-btn" class="primary" type="button">Embed</button>
          <button id="destroy-btn" class="secondary" type="button">Destroy</button>
        </div>
      </div>
      <p id="error-msg" class="error" hidden></p>
      <div id="embed-container" class="container"></div>
    </div>
  `;

  const inputEl = document.querySelector<HTMLInputElement>('#url-input');
  const embedBtn = document.querySelector<HTMLButtonElement>('#embed-btn');
  const destroyBtn = document.querySelector<HTMLButtonElement>('#destroy-btn');
  const errorEl = document.querySelector<HTMLParagraphElement>('#error-msg');
  const containerEl = document.querySelector<HTMLDivElement>('#embed-container');

  let handle: EmbedSystemHandle | null = null;

  const setError = (message: string) => {
    if (!errorEl) {
      return;
    }
    errorEl.textContent = message;
    errorEl.hidden = !message;
  };

  const handleEmbed = () => {
    if (!inputEl || !containerEl) {
      return;
    }
    setError('');
    handle?.destroy();
    handle = null;
    try {
      handle = embedSystem({
        url: inputEl.value,
        container: containerEl,
      });
    } catch (error) {
      setError(error instanceof Error ? error.message : String(error));
    }
  };

  embedBtn?.addEventListener('click', handleEmbed);
  inputEl?.addEventListener('keydown', (event) => {
    if (event.key === 'Enter') {
      handleEmbed();
    }
  });
  destroyBtn?.addEventListener('click', () => {
    handle?.destroy();
    handle = null;
    setError('');
  });
}
