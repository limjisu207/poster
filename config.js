/* ─────────────────────────────────────────────
   오름 감귤연구소 앱 「연구 노트」 · AI 연결 설정 (한 곳에 모음)

   ⚠ 이 파일은 GitHub와 GitHub Pages에 공개됩니다.
     API 키·비밀번호는 절대 여기에 넣지 마세요.
     키는 중계 서버(endpoint) 쪽에만 둡니다. → docs/AI추천.md

   지금 상태: 연결 안 함 (mode: 'off')
   → 결과 화면의 AI 추천 자리는 "규칙 추천"을 대신 보여 줍니다.
   ───────────────────────────────────────────── */
window.OREUM_CONFIG = {
  ai: {
    // 'off'   : 연결 안 함. AI를 부르지 않고 규칙 추천을 보여 줌 (지금)
    // 'proxy' : endpoint의 중계 서버로 요청을 보냄
    mode: 'off',

    // 중계 서버 주소 (예: 'https://내-서버/api/oreum-recommend'). mode가 'proxy'일 때만 씀
    endpoint: '',

    // 중계 서버가 Claude에 요청할 때 쓸 값 (서버가 이 값을 그대로 써도 되고, 서버에서 정해도 됨)
    model: 'claude-opus-5-5',
    effort: 'low',          // 추천 3곳 고르기는 짧은 일이라 빠르게

    // AI가 이 시간 안에 답하지 않으면 규칙 추천으로 대신함 (밀리초)
    timeoutMs: 12000,

    // AI에게 고르게 할 오름 수 (1~5). 코스 하나로 돌 수 있게 3곳
    picks: 3,

    // 매번 똑같이 보내는 고정 지시. 중계 서버가 이 파일을 읽어 system으로 보냄
    systemPromptPath: 'prompts/system-prompt.md',

    // AI가 참고할 재료 (오름·청은 oreums.json, 그 밖의 자료는 이 파일). 앱이 요청마다 관계있는 notes만 골라 보냄
    knowledgePath: 'ai-knowledge.json',

    // 요청·응답 형식 이름 (형식이 바뀌면 숫자를 올림)
    schemaVersion: 'oreum-ai-rec/1',

    // 내 컴퓨터 테스트용 (test-server/server.ps1)
    // 앱을 http://localhost:8790 에서 열었을 때만 이 설정으로 테스트 서버에 요청함.
    // GitHub Pages나 다른 주소에서는 위의 mode(지금 'off')를 그대로 따름.
    localTest: {
      port: 8790,
      endpoint: '/api/recommend',
      timeoutMs: 180000     // 테스트 AI(하위 에이전트)는 답이 느려서 3분까지 기다림
    }
  },

  // 가입·로그인과 '내 기록' 저장소 (Supabase). 표와 접근 규칙: supabase/schema.sql
  // 여기에는 프로젝트 주소와 "공개용 키(publishable 또는 anon)"만 넣어요. 공개돼도 되는 키예요.
  // ⚠ 관리자용 키(service_role, sb_secret_…)는 절대 넣지 마세요.
  supabase: {
    url: 'https://cishyzptkldbeokglpzq.supabase.co',             // 프로젝트 oreum-citrus-lab (서울)
    publishableKey: 'sb_publishable_LY-T4HrVa8_KVozoo4EP-w_yv_y1E-i',   // 공개용 키 (RLS가 데이터를 지켜 줌)
    idDomain: 'users.oreum-lab.app'   // 아이디를 가짜 메일 주소로 바꿀 때 붙이는 뒷부분 (schema.sql과 같아야 함)
  },

  // 오른쪽 아래 대화창 챗봇. 저장된 정보(oreums.json · ai-knowledge.json · match-data.json · docs) 안에서만 답함
  chat: {
    // 'off': AI 없이 앱이 저장된 자료에서 낱말로 찾아 답함 (지금) · 'proxy': endpoint 중계 서버로 보냄
    mode: 'off',
    endpoint: '',
    systemPromptPath: 'prompts/system-prompt.md',   // 「일 7. 대화창 (chat)」
    schemaVersion: 'oreum-chat/1',
    timeoutMs: 15000,
    historyTurns: 6,
    // 내 컴퓨터 테스트: http://localhost:8790 에서 열면 하위 에이전트 챗봇이 답함
    localTest: { port: 8790, endpoint: '/api/chat', timeoutMs: 180000 }
  }
};
