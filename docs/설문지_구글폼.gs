/**
 * 소도리할망 – 엑셀 양식으로 구글폼 설문 만들기
 *
 * 처음 한 번 설치하는 방법
 * 1. 구글폼에서 빈 양식을 하나 만들어요.
 * 2. 오른쪽 위 ⋮(더보기) → '스크립트 편집기'(또는 '확장 프로그램 → Apps Script')를 눌러요.
 * 3. 원래 있던 글을 모두 지우고 이 파일 내용을 통째로 붙여 넣은 뒤 저장(💾)해요.
 * 4. 구글폼 화면으로 돌아가 새로고침하면 위쪽에 '소도리할망' 메뉴가 생겨요.
 *
 * 쓰는 방법
 * 1. '소도리할망 → 엑셀로 설문 만들기'를 눌러요. (처음 한 번은 권한 허락 창이 떠요.)
 * 2. 창에서 '엑셀 양식 내려받기'로 양식을 받아 채워요.
 * 3. 채운 엑셀 파일을 골라 올리고, 미리보기를 확인한 뒤 '설문 만들기'를 눌러요.
 *
 * 양식 원본: docs/설문지_양식.xlsx
 */

const 양식_주소 =
  'https://github.com/pej3456-design/sodori-halmang/raw/main/docs/' +
  encodeURIComponent('설문지_양식.xlsx');

/** 구글폼을 열 때 위쪽에 '소도리할망' 메뉴를 붙여요. */
function onOpen() {
  FormApp.getUi()
    .createMenu('소도리할망')
    .addItem('엑셀로 설문 만들기', 'openUploader')
    .addToUi();
}

/** 엑셀을 올리는 창을 열어요. */
function openUploader() {
  const html = HtmlService.createHtmlOutput(화면())
    .setWidth(560)
    .setHeight(620);
  FormApp.getUi().showModalDialog(html, '엑셀로 설문 만들기');
}

/** 창에서 물어봐요: 지금 양식에 문항이 몇 개 있는지 */
function getFormInfo() {
  return { 문항수: FormApp.getActiveForm().getItems().length, 양식주소: 양식_주소 };
}

/**
 * 창에서 읽은 엑셀 내용으로 설문을 만들어요.
 * @param {Object} data  { 설정: {...}, 문항: [...] }
 * @param {boolean} 지우기  있던 문항을 지워도 되는지
 */
function buildForm(data, 지우기) {
  const form = FormApp.getActiveForm();
  const 있던문항 = form.getItems();
  if (있던문항.length > 0) {
    if (!지우기) throw new Error('이미 문항이 있어요. 지워도 된다는 칸에 체크해 주세요.');
    있던문항.forEach(function (item) { form.deleteItem(item); });
  }

  const 설정 = data.설정 || {};
  if (설정.제목) form.setTitle(설정.제목);
  form.setDescription(설정.설명 || '');
  if (설정.마무리) form.setConfirmationMessage(설정.마무리);
  이메일수집끄기(form);

  const 경고 = [];
  let 지금묶음 = null;
  data.문항.forEach(function (q, i) {
    const 번호 = i + 1;
    // 묶음 이름이 바뀌면 새 페이지를 시작해요. (비어 있으면 앞 페이지에 이어서)
    if (q.묶음 && q.묶음 !== 지금묶음) {
      if (i === 0) form.addSectionHeaderItem().setTitle(q.묶음);
      else form.addPageBreakItem().setTitle(q.묶음);
      지금묶음 = q.묶음;
    }

    // ① 질문과 보기 – 여기서 문제가 생기면 몇 번 문항인지 알려 주고 멈춰요.
    const 제목 = (설정.번호 ? 번호 + '. ' : '') + q.질문;
    let item = null;
    try {
      if (q.종류 === '객관식') item = form.addMultipleChoiceItem();
      else if (q.종류 === '체크박스') item = form.addCheckboxItem();
      else if (q.종류 === '단답형') item = form.addTextItem();
      else item = form.addParagraphTextItem();
      item.setTitle(제목);
      if (q.보기.length) item.setChoiceValues(q.보기);
      item.setRequired(!!q.필수);
    } catch (e) {
      if (item) { try { form.deleteItem(item); } catch (e2) { /* 그대로 둬요 */ } }
      throw new Error(번호 + '번 문항을 만들다 멈췄어요: ' + e.message +
        (경고.length ? ' / ' + 경고.join(' / ') : ''));
    }

    // ② '기타' 칸과 '몇 개까지' 제한 – 안 되면 빼고 다음 문항으로 넘어가요.
    if (q.기타) {
      try { item.showOtherOption(true); }
      catch (e) { 경고.push(번호 + "번: '기타' 칸을 붙이지 못했어요 (" + e.message + ')'); }
    }
    if (q.최대) {
      try {
        item.setValidation(
          FormApp.createCheckboxValidation()
            .setHelpText(q.최대 + '개까지만 골라 주세요.')
            .requireSelectAtMost(q.최대)
            .build()
        );
      } catch (e) { 경고.push(번호 + '번: ' + q.최대 + '개까지 제한을 걸지 못했어요 (' + e.message + ')'); }
    }
  });

  return { 문항수: data.문항.length, 미리보기: form.getPublishedUrl(), 경고: 경고 };
}

/** 이메일 주소를 모으지 않게 설정해요. (구글폼 버전에 따라 방법이 달라서 둘 다 시도해요.) */
function 이메일수집끄기(form) {
  try {
    form.setEmailCollectionType(FormApp.EmailCollectionType.DO_NOT_COLLECT);
  } catch (e) {
    try { form.setCollectEmail(false); } catch (e2) { /* 설정 탭에서 직접 꺼 주세요 */ }
  }
}

/** 엑셀을 올리는 창의 모습과 동작이에요. 엑셀은 이 창 안(내 브라우저)에서 읽어요. */
function 화면() {
  return `<!DOCTYPE html>
<html><head><base target="_blank">
<meta charset="utf-8">
<script src="https://cdn.sheetjs.com/xlsx-0.20.3/package/dist/xlsx.full.min.js"></script>
<style>
  body { font-family: 'Malgun Gothic', sans-serif; font-size: 14px; color: #222; margin: 4px 8px; }
  h3 { color: #135D7A; margin: 14px 0 6px; font-size: 15px; }
  .btn { display: inline-block; padding: 8px 14px; border-radius: 6px; border: 0; font-size: 14px; cursor: pointer; text-decoration: none; }
  .main { background: #135D7A; color: #fff; }
  .main:disabled { background: #9bb; cursor: default; }
  .sub { background: #FF8A1F; color: #fff; }
  .muted { color: #666; font-size: 13px; }
  .err { color: #c0392b; }
  .ok { color: #1e7d32; }
  ol { list-style: none; padding-left: 10px; margin: 6px 0; max-height: 220px; overflow-y: auto; border: 1px solid #ddd; border-radius: 6px; padding-top: 6px; padding-bottom: 6px; }
  li { margin: 3px 0; }
  .tag { font-size: 12px; color: #135D7A; background: #E3ECF4; border-radius: 4px; padding: 1px 5px; margin-left: 4px; }
  .sec { font-weight: bold; color: #FF8A1F; margin-top: 8px; }
</style></head>
<body>
  <h3>① 엑셀 양식 받기</h3>
  <a id="dl" class="btn sub" href="#">엑셀 양식 내려받기</a>
  <div class="muted">제목·설명을 쓰고, 한 줄에 질문 하나씩 유형·필수·보기를 채워 저장해 주세요.</div>

  <h3>② 채운 엑셀 올리기</h3>
  <input type="file" id="file" accept=".xlsx,.xls">
  <div id="msg"></div>
  <ol id="list" style="display:none"></ol>

  <h3>③ 설문 만들기</h3>
  <div id="oldBox" style="display:none">
    <label><input type="checkbox" id="removeOld"> <span id="oldText"></span></label>
  </div>
  <button id="go" class="btn main" disabled>설문 만들기</button>
  <div id="result"></div>

<script>
  var 읽은내용 = null;
  var 있던수 = 0;
  var 종류목록 = ['객관식', '체크박스', '주관식'];

  google.script.run.withSuccessHandler(function (info) {
    있던수 = info.문항수;
    document.getElementById('dl').href = info.양식주소;
    if (있던수 > 0) {
      document.getElementById('oldBox').style.display = 'block';
      document.getElementById('oldText').textContent = '이 양식에 있던 문항 ' + 있던수 + '개를 지우고 새로 만들어요';
    }
  }).getFormInfo();

  function 글(v) { return v === undefined || v === null ? '' : String(v).trim(); }
  function 예(v) { return 글(v) === '예'; }
  function 보여주기(html, cls) { var m = document.getElementById('msg'); m.className = cls || ''; m.innerHTML = html; }

  document.getElementById('file').addEventListener('change', function (e) {
    var f = e.target.files[0];
    읽은내용 = null; 단추상태();
    document.getElementById('list').style.display = 'none';
    if (!f) return;
    if (typeof XLSX === 'undefined') { 보여주기('엑셀을 읽는 도구를 불러오지 못했어요. 인터넷 연결을 확인하고 창을 다시 열어 주세요.', 'err'); return; }
    var reader = new FileReader();
    reader.onload = function (ev) {
      try { 읽기(XLSX.read(new Uint8Array(ev.target.result), { type: 'array' })); }
      catch (err) { 보여주기('엑셀 파일을 읽지 못했어요: ' + err.message, 'err'); }
    };
    reader.readAsArrayBuffer(f);
  });

  /**
   * 양식 모양 (설문지 시트)
   *   설문 제목 | (제목)
   *   설문 설명 | (설명)
   *   ※ 안내 글
   *   번호 | 질문 | 유형 | 필수 | 보기1 | 보기2 | … | 보기10
   *   1    | …    | 객관식 | O  | …
   * 유형: 객관식(하나만) / 체크박스(여러 개) / 주관식(글로 답변)
   * 필수: O 또는 X. 비우면 객관식·체크박스는 O, 주관식은 X.
   * 보기에 '기타'라고 쓰면 구글폼의 '기타: ____' 칸으로 바꿔요.
   * 체크박스 질문에 '(2개까지 …)'처럼 쓰면 그 개수까지만 고르게 막아요.
   */
  function 읽기(wb) {
    var 이름 = wb.SheetNames.indexOf('설문지') >= 0 ? '설문지' : wb.SheetNames[0];
    var 줄들 = XLSX.utils.sheet_to_json(wb.Sheets[이름], { header: 1, defval: '', raw: false });

    var 설정 = { 제목: '', 설명: '', 마무리: '', 번호: true };
    var 머리줄 = -1;
    for (var i = 0; i < 줄들.length; i++) {
      var 칸들 = 줄들[i].map(글);
      if (칸들.indexOf('질문') >= 0 && 칸들.indexOf('유형') >= 0) { 머리줄 = i; break; }
      if (칸들[0] === '설문 제목') 설정.제목 = 칸들[1];
      else if (칸들[0] === '설문 설명') 설정.설명 = 칸들[1];
    }
    if (머리줄 < 0) { 보여주기("'번호 | 질문 | 유형 | 필수 | 보기1 …' 머리줄을 찾지 못했어요. 내려받은 양식을 그대로 써 주세요.", 'err'); return; }

    var 머리 = 줄들[머리줄].map(글);
    var c = { 질문: 머리.indexOf('질문'), 종류: 머리.indexOf('유형'), 필수: 머리.indexOf('필수') };
    var 보기칸 = [];
    머리.forEach(function (h, i) { if (/^보기\\s*\\d+$/.test(h)) 보기칸.push(i); });

    var 문항 = [], 문제 = [];
    for (var r = 머리줄 + 1; r < 줄들.length; r++) {
      var row = 줄들[r];
      var 질문 = 글(row[c.질문]);
      if (!질문) continue;
      var 줄 = r + 1;
      var 종류 = 글(row[c.종류]);
      var 보기 = 보기칸.map(function (i) { return 글(row[i]); }).filter(function (v) { return v; });
      var 필수칸 = c.필수 >= 0 ? 글(row[c.필수]).toUpperCase() : '';
      var 필수 = 필수칸 === 'O' || 필수칸 === '○' ? true : 필수칸 === 'X' ? false : 종류 !== '주관식';
      var 기타 = 보기.some(function (v) { return /^기타/.test(v); });
      보기 = 보기.filter(function (v) { return !/^기타/.test(v); });
      var 개수 = 질문.match(/(\\d+)\\s*개까지/);

      if (종류목록.indexOf(종류) < 0) 문제.push(줄 + '번째 줄: 유형은 객관식·체크박스·주관식 중 하나여야 해요.');
      if (필수칸 && ['O', '○', 'X'].indexOf(필수칸) < 0) 문제.push(줄 + '번째 줄: 필수 칸에는 O 또는 X를 써 주세요.');
      if (종류 !== '주관식' && 보기.length === 0) 문제.push(줄 + '번째 줄: 보기를 하나 이상 써 주세요.');
      if (new Set(보기).size !== 보기.length) 문제.push(줄 + '번째 줄: 똑같은 보기가 두 번 있어요.');
      문항.push({
        묶음: '', 질문: 질문, 종류: 종류, 필수: 필수,
        최대: 종류 === '체크박스' && 개수 ? parseInt(개수[1], 10) : 0,
        기타: 종류 !== '주관식' && 기타,
        보기: 종류 !== '주관식' ? 보기 : []
      });
    }
    if (문항.length === 0) 문제.push('질문이 하나도 없어요.');

    미리보기(설정, 문항);
    if (문제.length) { 보여주기('<b>고칠 곳이 있어요</b><br>' + 문제.map(안전).join('<br>'), 'err'); return; }
    보여주기('✔ "' + 안전(설정.제목 || '(제목 없음)') + '" – 문항 ' + 문항.length + '개를 읽었어요. 아래에서 확인해 주세요.', 'ok');
    읽은내용 = { 설정: 설정, 문항: 문항 };
    단추상태();
  }

  function 안전(s) { var d = document.createElement('div'); d.textContent = s; return d.innerHTML; }

  function 미리보기(설정, 문항) {
    var ol = document.getElementById('list'); ol.innerHTML = '';
    var 지금 = null;
    문항.forEach(function (q, n) {
      if (q.묶음 && q.묶음 !== 지금) { var s = document.createElement('li'); s.className = 'sec'; s.textContent = q.묶음; ol.appendChild(s); 지금 = q.묶음; }
      var li = document.createElement('li');
      li.textContent = (설정.번호 ? (n + 1) + '. ' : '• ') + q.질문;
      var 표 = q.종류 + (q.보기.length ? ' · 보기 ' + q.보기.length : '') + (q.최대 ? ' · ' + q.최대 + '개까지' : '') + (q.기타 ? ' · 기타' : '') + (q.필수 ? ' · 필수' : '');
      var t = document.createElement('span'); t.className = 'tag'; t.textContent = 표; li.appendChild(t);
      ol.appendChild(li);
    });
    ol.style.display = 'block';
  }

  function 단추상태() {
    var ok = !!읽은내용 && (있던수 === 0 || document.getElementById('removeOld').checked);
    document.getElementById('go').disabled = !ok;
  }
  document.getElementById('removeOld').addEventListener('change', 단추상태);

  document.getElementById('go').addEventListener('click', function () {
    var go = document.getElementById('go'), res = document.getElementById('result');
    go.disabled = true; res.className = 'muted'; res.textContent = '만들고 있어요… 잠시만 기다려 주세요.';
    google.script.run
      .withSuccessHandler(function (r) {
        res.className = 'ok';
        res.innerHTML = '✔ 문항 ' + r.문항수 + '개로 설문을 만들었어요! 이 창을 닫고 구글폼 화면을 새로고침해 주세요.<br><a href="' + r.미리보기 + '">응답 화면 미리 보기</a>' +
          (r.경고 && r.경고.length ? '<div class="err" style="margin-top:6px"><b>구글폼에서 직접 설정해 주세요</b><br>' + r.경고.map(안전).join('<br>') + '</div>' : '');
      })
      .withFailureHandler(function (err) {
        res.className = 'err'; res.textContent = '만들지 못했어요: ' + err.message; 단추상태();
      })
      .buildForm(읽은내용, document.getElementById('removeOld').checked);
  });
</script>
</body></html>`;
}
