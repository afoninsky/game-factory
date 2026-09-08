// Browser capabilities stay behind the same game-owned Dart interfaces as Android.
(() => {
  const prefsKey = 'arcane_frontier.presentation.v1';
  let audio = null;
  let voices = 0;
  const sounds = new Map();
  const cues = ['ui', 'step', 'heat', 'cold', 'force', 'impact', 'pickup', 'return', 'failure'];
  let audioLoading = null;
  function saveBridge(saveKey, lockKey) {
    let unlock = null;
    let acquisition = null;
    return {
      acquire() {
        if (unlock) return Promise.resolve('ready');
        if (acquisition) return acquisition;
        if (!navigator.locks) return Promise.resolve('unsupported');
        const attempt = () => new Promise(resolve => {
          try {
            navigator.locks.request(lockKey, {ifAvailable: true}, lock => {
              if (!lock) { resolve('elsewhere'); return; }
              return new Promise(release => { unlock = release; resolve('ready'); });
            }).catch(() => resolve('unsupported'));
          } catch (_) { resolve('unsupported'); }
        });
        acquisition = (async () => {
          // A same-tab navigation can start the replacement document a few
          // milliseconds before the browser releases the old document's lock.
          // Retry only the atomic ifAvailable request; never share ownership.
          for (let retry = 0; retry < 5; retry++) {
            const status = await attempt();
            if (status !== 'elsewhere' || retry === 4) return status;
            await new Promise(resolve => setTimeout(resolve, 50));
          }
          return 'elsewhere';
        })().finally(() => { acquisition = null; });
        return acquisition;
      },
      release() { const release = unlock; unlock = null; if (release) release(); },
      read() {
        if (!unlock) throw new Error('Location has no writer ownership');
        return localStorage.getItem(saveKey);
      },
      write(value) {
        if (!unlock) throw new Error('Location has no writer ownership');
        localStorage.setItem(saveKey, value);
      },
    };
  }
  window.trainingBridge = saveBridge('arcane_frontier.training.v1', 'arcane_frontier.training.writer');
  window.trainingV2Bridge = saveBridge('arcane_frontier.training.v2', 'arcane_frontier.training.v2.writer');
  window.campaignBridge = saveBridge('arcane_frontier.campaign.v1', 'arcane_frontier.campaign.writer');
  window.atlasBridge = {
    ...saveBridge('arcane_frontier.p0.3.v1', 'arcane_frontier.p0.3.writer'),
    legacy() { return localStorage.getItem('arcane_frontier.p0.2.v1') ?? localStorage.getItem('arcane_frontier.p0.v1'); },
    preferences() { return localStorage.getItem(prefsKey); },
    setPreferences(value) { localStorage.setItem(prefsKey, value); },
    pad() {
      try {
        const pad = Array.from(navigator.getGamepads?.() || []).find(p => p?.connected && p.mapping === 'standard');
        return pad ? JSON.stringify({id: `${pad.index}:${pad.id}`, buttons: pad.buttons.map(b => b.value), axes: Array.from(pad.axes)}) : null;
      } catch (_) { return null; }
    },
    async enableSound() {
      try {
        audio ||= new (window.AudioContext || window.webkitAudioContext)();
        // Resume directly within the activation call, before fetching assets.
        const resumed = audio.resume();
        audioLoading ||= Promise.all(cues.map(async name => {
          const response = await fetch(new URL(`assets/assets/audio/${name}.wav`, document.baseURI));
          if (!response.ok) throw new Error('Sound asset unavailable');
          sounds.set(name, await audio.decodeAudioData(await response.arrayBuffer()));
        })).catch(() => { audioLoading = null; });
        await resumed;
        await audioLoading;
        return audio.state === 'running' && sounds.size === cues.length;
      } catch (_) { return false; }
    },
    sound(name, gain) {
      if (!audio || audio.state !== 'running' || !sounds.has(name) || voices >= 6) return;
      const source = audio.createBufferSource();
      const volume = audio.createGain();
      source.buffer = sounds.get(name);
      volume.gain.value = Math.min(.8, Math.max(0, gain));
      source.connect(volume).connect(audio.destination);
      voices++;
      source.onended = () => { voices--; source.disconnect(); volume.disconnect(); };
      source.start();
    },
  };
})();
