# CLAUDE.md

## 이 프로젝트는

- 제주 콘텐츠 AI 부트캠프 3기(초중급) 기업과제 DDA, 분야 BRAND. 만든 사람은 임지수.
- **가상 브랜드 「오름 감귤연구소」(OREUM CITRUS LAB)**: 오름마다 다른 맛의 감귤 청(150ml)을 팔고, 오름 스탬프를 모으며 제주를 "맛으로 수집"하는 브랜드.
- **앱 「연구 노트」(`app.html`)**: 한 파일로 된 웹앱. 주요 기능은 아래와 같다.
  - 맞춤 오름 코스
  - QR 스탬프와 걸음 스탬프
  - 판매처 재고·택배 주문
  - 내 기록(로그인)
  - 관리자, 대화창
  - 한국어·English
- 설문 50건은 **AI로 만든 가상 응답**이다. 자료에 쓸 때는 반드시 그렇게 표기한다.
- 수료식은 2026-12-23 09:00. 발표는 1인 3분 이내이고, 직접 말로 설명해야 한다.

## 주소

- GitHub: https://github.com/limjisu207/poster (공개 저장소, main에 푸시하면 Vercel이 자동 배포)
- GitHub Pages: https://limjisu207.github.io/poster/ (발표자료 `/pitch.html`)
- Vercel: https://poster-orpin-zeta.vercel.app (앱 `/app.html`)

## 무엇을 참고하면 좋은가

| 알고 싶은 것 | 볼 파일 |
|---|---|
| 지금까지 한 일 (최근 작업은 맨 아래) | `개발일지.md` |
| 자료 보는 순서, 한 장 요약 | `README.md`, `index.html` |
| 기획 전체 | `docs/기획서.md` |
| 브랜드(로고·색·패키지) | `docs/브랜드.md`, `assets/brand/` |
| 사용자·기능·화면 | `docs/페르소나.md`, `docs/기능목록.md`, `docs/화면목록.md`, `flow.html` |
| 말투·디자인 규칙 | `docs/콘셉트.md`, `concept.html` |
| 오름·청 데이터 | `oreums.json`, `docs/상품.md`, `match-data.json` |
| AI 추천·대화창 | `docs/AI추천.md`, `docs/챗봇.md`, `prompts/system-prompt.md`, `ai-knowledge.json`, `config.js` |
| 로그인·DB 규칙 | `supabase/schema.sql`, `supabase/admin.sql` |
| 안드로이드 앱 | `android/README.md`, `.github/workflows/android-apk.yml` |
| 최종 발표 | `pitch.html`, `발표대본.md`, `발표대본_읽기용.html`, `발표음성/`, `발표영상.mp4` |
| 담당자 관점 검토 | `담당자피드백.md`, `docs/관광객피드백.md` |
| 설문 결과 | `report.html`, `report.xlsx`, `report.docx`, `docs/설문결과.xlsx` |

## 로컬에서 보기

- `test-server/server.ps1`을 실행하면 프로젝트 폴더를 http://localhost:8790 에서 볼 수 있다.
- 한글 파일 주소는 퍼센트 인코딩해서 연다.

## 꼭 지킬 것

- 답은 한국어로, 쉬운 말로 한다.
- 깃허브 푸시는 사용자가 해 달라고 하기 전까지 묻지도 제안하지도 않는다. 푸시하기 전에는 API 키·비밀번호가 들어 있지 않은지 먼저 점검한다.
- 화면 코드에는 Supabase 공개용 키만 쓴다. 관리자용 키(service_role, `sb_secret_…`)는 어디에도 넣지 않는다.
- 다른 사람이 남의 데이터를 읽거나 고칠 수 없게 접근 규칙(RLS)을 유지한다.
- 비밀번호와 인증 번호는 묻지 않는다. 사용자가 직접 입력한다.
- `오늘뭐먹지/config.js`, `.env`, 서명 키(`*.jks`, `keystore.properties`)는 올리거나 보여 주지 않는다.
- 캡처할 때는 시연용 계정과 가짜 데이터만 쓴다. 비밀번호, 키, 개인정보가 보이면 가린다.

## 개발일지 규칙

- 작업 하나가 끝날 때마다 `개발일지.md`에 내용을 이어서 적는다.
- 오늘 날짜 제목(`## YYYY-MM-DD (N일차) · 한 줄 주제`)이 이미 있으면 그 아래에 줄을 더한다. 없으면 파일 맨 아래에 새 날짜 제목을 만든다.
- 이미 적힌 내용은 지우거나 고치지 않는다. 사실이 틀린 경우만 고친다.
- 적을 내용:
  - 무엇을 만들거나 고쳤는지
  - 어떤 파일인지 (`파일명`)
  - 왜 그렇게 했는지 (필요할 때만)
- 쉬운 말로 짧게 쓴다. 비밀번호, API 키, 개인정보는 적지 않는다.
