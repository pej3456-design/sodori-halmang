// ─────────────────────────────────────────────────────────────
// AI 할망 연결부 — 요청을 만들고, AI를 부르고, 답을 확인해요.
//
//   요청 = { task, input(아이가 누르거나 쓴 것), materials(재료), answer_format }
//   답   = system-prompt.md 5장의 JSON. 확인을 통과한 답만 화면에 넘겨요.
//
// 연결이 꺼져 있거나(config.js mode:'off'), 시간이 넘거나, 답이 규칙에 맞지 않으면
// { ok:false, why } 를 돌려줘요. 그러면 화면은 지금 쓰던 고정 문구를 보여 줘요.
// ─────────────────────────────────────────────────────────────
(function () {
  const C = window.HALMANG_AI_CONFIG || { mode: 'off' };
  let sampleFn = null;      // claude.ai 안에서만 생겨요
  let systemText = null;    // prompts/system-prompt.md 내용
  let systemLoading = null;

  // 답의 모양을 요청에도 짧게 적어 보내요 (자세한 규칙은 시스템 프롬프트에 있어요)
  const FORMAT = {
    explain: '{"ok":true,"words":[{"jeju","meaning","explain","example"}]}',
    quiz: '{"ok":true,"items":[{"jeju","question","answer","options":[3개],"right","wrong"}]}',
    answer: '{"ok":true,"text":"두 문장 안"}',
    story: '{"ok":true,"tale_id":"...","scenes":["..."]}'
  };

  const WHY = {
    off: 'AI 연결 안 함',
    task_off: '이 자리는 AI를 끔',
    no_system: '시스템 프롬프트를 읽지 못함',
    timeout: '시간 안에 답이 없음',
    error: 'AI 연결 오류',
    not_json: '답이 JSON 모양이 아님',
    declined: 'AI가 재료로 답할 수 없다고 함',
    invalid: '답이 규칙에 맞지 않음'
  };

  // 지금 실제로 쓸 수 있는 연결 방법
  function mode() {
    if (C.mode === 'claude') return sampleFn ? 'claude' : 'off';
    if (C.mode === 'server') return C.server && C.server.url ? 'server' : 'off';
    return 'off';
  }
  function on(task) {
    if (mode() === 'off') return false;
    if (C.tasks && C.tasks[task] === false) return false;
    if (task === 'story' && mode() !== 'claude') return false; // 도구를 쓰는 자리라 claude에서만
    return true;
  }

  async function system() {
    if (systemText) return systemText;
    if (!systemLoading) {
      systemLoading = fetch(C.systemPromptFile || 'prompts/system-prompt.md', { cache: 'no-cache' })
        .then(r => (r.ok ? r.text() : null))
        .then(t => { systemText = t && t.trim() ? t : null; return systemText; })
        .catch(() => null)
        .finally(() => { if (!systemText) systemLoading = null; });
    }
    return systemLoading;
  }

  function withTimeout(p, ms) {
    return Promise.race([p, new Promise((_, no) => setTimeout(() => no({ code: 'timeout' }), ms))]);
  }

  function parseJSON(text) {
    const s = String(text || '');
    const a = s.indexOf('{'), b = s.lastIndexOf('}');
    if (a < 0 || b <= a) return null;
    try { return JSON.parse(s.slice(a, b + 1)); } catch (e) { return null; }
  }

  // ── 제주어 확인: 사전 단어를 지운 뒤에도 옛 글자(아래아 등)나 제주어 끝말이 남으면 사전 밖 제주어로 봐요
  const JEJU_ENDINGS = /(수다|마씀|쿠다|우꽈|수과|헙서|갑서|마심)(?![가-힣])/;
  function onlyDictJeju(text, dict) {
    let s = String(text || '');
    Object.keys(dict).sort((a, b) => b.length - a.length).forEach(w => { s = s.split(w).join(' '); });
    if (/[ᄀ-ᇿꥠ-꥿ힰ-퟿]/.test(s)) return false;
    if (JEJU_ENDINGS.test(s)) return false;
    return true;
  }
  const str = (v, max) => (typeof v === 'string' && v.trim() && v.trim().length <= max ? v.trim() : null);

  // ── 답 확인: 통과한 부분만 남겨요. 하나도 없으면 null
  const CHECK = {
    explain(obj, input, m) {
      const allowed = new Map((m.scene_words || []).map(w => [w.jeju, w.meaning]));
      const out = [];
      for (const w of Array.isArray(obj.words) ? obj.words : []) {
        if (!w || !allowed.has(w.jeju) || out.some(o => o.jeju === w.jeju)) continue;
        const explain = str(w.explain, 150), example = str(w.example, 100); // 흉내말·짝 비교가 들어가도록 넉넉히
        if (!explain || !example || !example.includes(w.jeju)) continue;
        if (!onlyDictJeju(explain + ' ' + example, m.dict)) continue;
        out.push({ jeju: w.jeju, meaning: allowed.get(w.jeju), explain, example });
      }
      return out.length ? { words: out } : null;
    },
    quiz(obj, input, m) {
      const list = Array.isArray(obj.items) ? obj.items : [];
      const items = (input.words || []).map(w => {
        const it = list.find(x => x && x.jeju === w.jeju);
        if (!it) return null;
        const question = str(it.question, 120), right = str(it.right, 140), wrong = str(it.wrong, 140);
        if (!question || !right || !wrong) return null;
        if (!onlyDictJeju([question, right, wrong].join(' '), m.dict)) return null;
        let opts = (Array.isArray(it.options) ? it.options : []).map(o => String(o || '').trim()).filter(Boolean);
        opts = opts.filter((o, i) => opts.indexOf(o) === i && o !== w.meaning).slice(0, 2);
        if (opts.length < 2 || opts.some(o => o.length > 12 || o.includes(w.meaning) || w.meaning.includes(o))) return null;
        return { jeju: w.jeju, question, answer: w.meaning, options: [w.meaning, ...opts], right, wrong };
      });
      return items.some(Boolean) ? { items } : null;
    },
    answer(obj, input, m) {
      const text = str(obj.text, 160);
      return text && onlyDictJeju(text, m.dict) ? { text } : null;
    }
  };

  async function send(task, sys, reqText) {
    const ms = (C.timeoutMs && C.timeoutMs[task]) || 8000;
    if (mode() === 'claude') {
      const prompt = `${sys}\n\n---\n\n# 이번 요청\n\n${reqText}\n\n위 요청에 4장의 규칙을 지키며 5장의 형식대로 JSON 하나만 답해.`;
      const r = await withTimeout(sampleFn(prompt, { modelTier: (C.modelTier && C.modelTier[task]) || 'quick' }), ms);
      return r && r.text;
    }
    const res = await withTimeout(fetch(C.server.url, {
      method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ task, system: sys, prompt: reqText })
    }), ms);
    if (!res.ok) throw { code: 'http ' + res.status };
    const j = await res.json();
    return j && j.text;
  }

  // 요청 하나를 보내고, 확인을 통과한 답만 돌려줘요
  async function call(task, input, materials) {
    if (mode() === 'off') return { ok: false, why: 'off', msg: WHY.off };
    if (!on(task)) return { ok: false, why: 'task_off', msg: WHY.task_off };
    const sys = await system();
    if (!sys) return { ok: false, why: 'no_system', msg: WHY.no_system };
    const { dict, ...sendMaterials } = materials;
    const request = { task, input, materials: sendMaterials, answer_format: FORMAT[task] };
    let text;
    try { text = await send(task, sys, JSON.stringify(request, null, 1)); }
    catch (e) { const why = e && e.code === 'timeout' ? 'timeout' : 'error'; return { ok: false, why, msg: WHY[why] }; }
    const obj = parseJSON(text);
    if (!obj) return { ok: false, why: 'not_json', msg: WHY.not_json };
    if (obj.ok === false) return { ok: false, why: 'declined', msg: WHY.declined + (obj.reason ? ` (${obj.reason})` : '') };
    const data = CHECK[task] ? CHECK[task](obj, input, materials) : obj;
    if (!data) return { ok: false, why: 'invalid', msg: WHY.invalid };
    return { ok: true, data };
  }

  // 도구를 쓰는 '이야기 다시 쓰기' 자리: 시스템 프롬프트를 앞에 붙여 그대로 보내요
  async function callWithTools(task, prompt, tools) {
    if (!on(task)) return null;
    const sys = await system();
    if (!sys) return null;
    const ms = (C.timeoutMs && C.timeoutMs[task]) || 25000;
    return withTimeout(sampleFn(`${sys}\n\n---\n\n# 이번 요청 (task: "${task}")\n\n${prompt}`,
      { tools, modelTier: (C.modelTier && C.modelTier[task]) || 'default' }), ms);
  }

  window.HalmangAI = {
    setSample(fn) { sampleFn = typeof fn === 'function' ? fn : null; },
    mode, on, call, callWithTools, onlyDictJeju,
    config: C
  };
})();
