# 연구 노트 안드로이드 앱 (APK)

배포된 주소 <https://poster-orpin-zeta.vercel.app/app.html> 를 앱 화면으로 보여 주는 앱입니다.
서버와 DB(Supabase)는 웹과 똑같이 쓰므로, 웹에서 가입한 아이디로 앱에서도 로그인하면 같은 기록이 보입니다.

| 항목 | 내용 |
|---|---|
| 앱 이름 | 연구 노트 |
| 아이콘 | 오름 감귤연구소 로고 (오름 능선 위로 뜨는 귤), 크림색 동그라미 바탕 |
| 패키지 이름 | `com.oreumcitruslab.researchnote` |
| 지원 | 안드로이드 7.0 이상 |
| 보여 주는 주소 | `app/build.gradle`의 `START_URL` 한 곳에서 바꿈 |
| 다른 주소 | 지도 같은 바깥 링크는 휴대폰 브라우저로 열림 |
| 뒤로 가기 | 앱 안의 이전 화면으로 가고, 첫 화면이면 앱을 닫음 |
| 인터넷이 없을 때 | "인터넷에 연결되지 않았어요" 화면과 다시 시도 버튼 |
| 키 | 앱 안에 키·비밀번호 없음. 웹과 같은 공개용 키만 씀 |

## GitHub에서 자동으로 만들기

내 컴퓨터에 Java·Android SDK가 없어도 됩니다. GitHub Actions가 만들어 줍니다.

1. `android/` 폴더나 `.github/workflows/android-apk.yml`이 바뀐 채로 `main`에 올라가면 자동으로 시작합니다.
   저장소의 **Actions → Android APK → Run workflow** 버튼으로도 시작할 수 있습니다.
2. 3~5분 뒤 실행 기록을 열고, 맨 아래 **Artifacts**의 `oreum-research-note-apk`를 내려받습니다(zip 안에 APK).
3. 휴대폰으로 APK를 옮겨 열고, "출처를 알 수 없는 앱 설치"를 이번만 허용해 설치합니다.

### 시험용(debug)과 정식(release)

| 종류 | 언제 | 특징 |
|---|---|---|
| 시험용 debug | 서명 키 Secrets가 없을 때 (처음) | 바로 설치해 볼 수 있음. 빌드할 때마다 서명이 달라서, 새 버전을 깔 때는 앱을 지우고 다시 설치해야 함 |
| 정식 release | Secrets 4개를 넣었을 때 | 늘 같은 키로 서명돼 그대로 업데이트됨. 나중에 Play 스토어에 올릴 때도 이 키를 씀 |

### 정식 서명 키 만들기 (원할 때만, 직접)

서명 키 파일과 비밀번호는 **GitHub 저장소에 올리지 않고**, 저장소의 Secrets에만 넣습니다. `.gitignore`가 `*.jks`, `*.keystore`, `keystore.properties`, `*.apk`를 막고 있습니다.

1. Java(JDK 17)를 설치하면 `keytool`이 생깁니다. PowerShell에서 (비밀번호는 직접 입력)
   ```powershell
   keytool -genkeypair -v -keystore release.jks -alias oreum -keyalg RSA -keysize 2048 -validity 10000
   ```
2. 키 파일을 글자로 바꿔 복사합니다.
   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("release.jks")) | Set-Clipboard
   ```
3. GitHub 저장소 → **Settings → Secrets and variables → Actions → New repository secret**에서 4개를 넣습니다.

   | 이름 | 값 |
   |---|---|
   | `ANDROID_KEYSTORE_BASE64` | 2번에서 복사한 글자 |
   | `ANDROID_KEYSTORE_PASSWORD` | 키 저장소 비밀번호 |
   | `ANDROID_KEY_ALIAS` | `oreum` |
   | `ANDROID_KEY_PASSWORD` | 키 비밀번호 |
4. `release.jks`와 비밀번호는 잃어버리면 같은 앱으로 업데이트할 수 없으니, 저장소 밖 안전한 곳에 따로 보관합니다.

## 내 컴퓨터에서 만들기 (Android Studio가 있을 때)

Android Studio로 `android` 폴더를 열고 **Build → Build APK(s)**. 서명하려면 `keystore.properties.example`을 `keystore.properties`로 복사해 값을 채웁니다(이 파일은 GitHub에 올라가지 않음).
