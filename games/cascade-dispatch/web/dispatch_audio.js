// Local audio only. Context activation stays inside the player's first gesture.
(() => {
  const names = ['tap', 'hold', 'deliver', 'cascade', 'clear', 'jam', 'blocked', 'undo', 'start', 'music'];
  let context, musicNode, musicGain, sfxGain, loading;
  let active = true, music = true, sound = true, requested = false, lastSound = 0;
  const buffers = new Map(), voices = new Set();
  const db = value => Math.pow(10, value / 20);
  const audio = window.cascadeAudio = {
    played: 0,
    configure(config) {
      ({ active, music, sound } = JSON.parse(config));
      if (!active) {
        for (const voice of voices) { try { voice.stop(); } catch (_) {} }
        if (context?.state === 'running') context.suspend().catch(() => {});
      } else if (requested) {
        context?.resume().then(updateMusic).catch(() => {});
      }
      updateMusic();
    },
    feedback(event, haptics) {
      if (!active) return;
      if (haptics && navigator.vibrate) {
        try { navigator.vibrate(["jam", "blocked"].includes(event) ? [8, 30, 8] : 6); } catch (_) {}
      }
      requested = true;
      try {
        context ??= new (window.AudioContext || window.webkitAudioContext)();
        if (!musicGain) {
          musicGain = context.createGain(); musicGain.gain.value = db(-19); musicGain.connect(context.destination);
          sfxGain = context.createGain(); sfxGain.gain.value = db(-5); sfxGain.connect(context.destination);
        }
        context.resume().catch(() => {});
        loading ??= Promise.all(names.map(async name => {
          try {
            const response = await fetch(`assets/assets/audio/${name}.wav`);
            if (!response.ok) return;
            buffers.set(name, await context.decodeAudioData(await response.arrayBuffer()));
          } catch (_) { /* Each optional asset has an independent silent fallback. */ }
        })).then(updateMusic);
        loading.then(() => play(event)).catch(() => {});
      } catch (_) { /* Silent play remains complete. */ }
    },
    state() { return { context: context?.state ?? 'uninitialized', loaded: buffers.size, voices: voices.size, music: !!musicNode, active, played: audio.played }; }
  };
  function updateMusic() {
    if (!context || !musicGain) return;
    if ((!active || !music) && musicNode) {
      try { musicNode.stop(); } catch (_) {} musicNode = null;
    }
    if (active && music && requested && !musicNode && buffers.has('music') && context.state === 'running') {
      musicNode = context.createBufferSource(); musicNode.buffer = buffers.get('music');
      musicNode.loop = true; musicNode.connect(musicGain); musicNode.start();
    }
    if (sfxGain) sfxGain.gain.value = sound ? db(-5) : 0;
  }
  function play(event) {
    if (!sound || !active || context.state !== 'running' || !buffers.has(event)) return;
    const now = context.currentTime;
    if (now - lastSound < .045) return;
    lastSound = now;
    if (voices.size >= 4) { try { voices.values().next().value.stop(); } catch (_) {} }
    const voice = context.createBufferSource(); voice.buffer = buffers.get(event);
    voice.playbackRate.value = ['clear', 'cascade', 'start'].includes(event) ? 1 : .98 + Math.random() * .04;
    voice.connect(sfxGain); voices.add(voice); voice.onended = () => { voices.delete(voice); voice.disconnect(); };
    voice.start(); audio.played++;
    musicGain.gain.cancelScheduledValues(now);
    musicGain.gain.setTargetAtTime(db(-26), now, .035);
    musicGain.gain.setTargetAtTime(db(-19), now + .35, .25);
  }
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) context?.suspend().catch(() => {});
    else if (active && requested) context?.resume().then(updateMusic).catch(() => {});
  });
})();
