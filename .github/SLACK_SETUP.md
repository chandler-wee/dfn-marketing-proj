# 🔔 슬랙 봇 설정 가이드

마케팅 브레인의 슬랙 알림 기능을 사용하기 위한 설정 가이드입니다.
이 가이드를 따라 설정하면, Git 저장소에 문서가 추가/수정될 때 팀원에게 슬랙 DM으로 자동 알림이 전송됩니다.

---

## 목차

1. [Slack App 생성](#1-slack-app-생성)
2. [Bot Token 발급 및 권한 설정](#2-bot-token-발급-및-권한-설정)
3. [GitHub Secrets에 토큰 등록](#3-github-secrets에-토큰-등록)
4. [팀원 슬랙 사용자 ID 확인](#4-팀원-슬랙-사용자-id-확인)
5. [slack-config.json 팀원 정보 입력](#5-slack-configjson-팀원-정보-입력)
6. [동작 테스트](#6-동작-테스트)
7. [문제 해결](#7-문제-해결)

---

## 1. Slack App 생성

### 1.1 Slack API 사이트 접속

1. [https://api.slack.com/apps](https://api.slack.com/apps) 에 접속합니다.
2. 슬랙 워크스페이스 관리자 계정으로 로그인합니다.

### 1.2 새 앱 만들기

1. 우측 상단의 **"Create New App"** 버튼을 클릭합니다.
2. **"From scratch"** 를 선택합니다.
3. 다음 정보를 입력합니다:
   - **App Name**: `마케팅 브레인 알림봇` (원하는 이름으로 변경 가능)
   - **Pick a workspace**: 팀에서 사용하는 슬랙 워크스페이스를 선택합니다.
4. **"Create App"** 버튼을 클릭합니다.

---

## 2. Bot Token 발급 및 권한 설정

### 2.1 권한 스코프 추가

1. 앱 설정 페이지 좌측 메뉴에서 **"OAuth & Permissions"** 를 클릭합니다.
2. 페이지를 아래로 스크롤하여 **"Scopes"** 섹션을 찾습니다.
3. **"Bot Token Scopes"** 아래의 **"Add an OAuth Scope"** 버튼을 클릭합니다.
4. 다음 두 가지 권한을 추가합니다:

| 스코프 | 용도 |
|--------|------|
| `chat:write` | 팀원에게 DM 메시지를 전송하기 위해 필요 |
| `users:read` | 팀원의 슬랙 사용자 정보를 조회하기 위해 필요 |

### 2.2 앱 설치 및 토큰 발급

1. 같은 **"OAuth & Permissions"** 페이지 상단으로 스크롤합니다.
2. **"Install to Workspace"** 버튼을 클릭합니다.
3. 권한 요청 화면에서 **"허용"** 을 클릭합니다.
4. 설치가 완료되면 **"Bot User OAuth Token"** 이 생성됩니다.
5. `xoxb-` 로 시작하는 토큰 값을 복사합니다.

> ⚠️ **주의**: 이 토큰은 절대 코드에 직접 포함하거나 공개 저장소에 커밋하지 마세요.

---

## 3. GitHub Secrets에 토큰 등록

### 3.1 저장소 Secrets 설정 페이지 이동

1. GitHub에서 이 저장소 페이지로 이동합니다.
2. 상단 탭에서 **"Settings"** 를 클릭합니다.
3. 좌측 메뉴에서 **"Secrets and variables"** → **"Actions"** 를 클릭합니다.

### 3.2 시크릿 등록

1. **"New repository secret"** 버튼을 클릭합니다.
2. 다음 정보를 입력합니다:
   - **Name**: `SLACK_BOT_TOKEN`
   - **Secret**: 2단계에서 복사한 `xoxb-...` 토큰 값을 붙여넣습니다.
3. **"Add secret"** 버튼을 클릭합니다.

> ✅ 등록이 완료되면 GitHub Actions 워크플로우에서 `${{ secrets.SLACK_BOT_TOKEN }}`으로 토큰에 접근할 수 있습니다.

---

## 4. 팀원 슬랙 사용자 ID 확인

슬랙 알림을 받을 팀원의 **슬랙 사용자 ID** (Member ID)를 확인해야 합니다.
사용자 ID는 `U` 로 시작하는 영숫자 문자열입니다 (예: `U04ABCD1234`).

### 방법 1: 슬랙 데스크톱/웹 앱에서 확인 (권장)

1. 슬랙에서 해당 팀원의 **프로필 사진** 을 클릭합니다.
2. 프로필 팝업에서 **점 세 개 메뉴(⋯)** 를 클릭합니다.
3. **"Copy member ID"** (멤버 ID 복사)를 선택합니다.
4. 클립보드에 복사된 ID를 메모합니다.

### 방법 2: 슬랙 프로필 페이지에서 확인

1. 슬랙에서 해당 팀원의 **프로필** 을 엽니다.
2. 프로필 하단에 표시되는 **Member ID** 를 확인합니다.

> 💡 **팁**: 자신의 사용자 ID를 확인하려면 슬랙에서 자신의 프로필을 열면 됩니다.

---

## 5. slack-config.json 팀원 정보 입력

### 5.1 설정 파일 위치

설정 파일은 `.github/slack-config.json` 에 있습니다.

### 5.2 팀원 정보 수정

파일을 열고 각 팀원의 정보를 실제 값으로 교체합니다:

```json
{
  "team_members": [
    {
      "name": "홍길동",
      "slack_user_id": "U04ABCD1234",
      "notify_on": ["analysis", "data", "definitions", "requirements"]
    },
    {
      "name": "김철수",
      "slack_user_id": "U04EFGH5678",
      "notify_on": ["analysis", "data"]
    },
    {
      "name": "이영희",
      "slack_user_id": "U04IJKL9012",
      "notify_on": ["analysis", "definitions", "requirements"]
    }
  ],
  "notification_defaults": {
    "enabled": true,
    "include_commit_link": true,
    "include_file_summary": true
  }
}
```

### 5.3 필드 설명

| 필드 | 설명 | 예시 |
|------|------|------|
| `name` | 팀원 이름 (알림 로그에 표시) | `"홍길동"` |
| `slack_user_id` | 4단계에서 확인한 슬랙 사용자 ID | `"U04ABCD1234"` |
| `notify_on` | 알림을 받을 변경 유형 목록 | `["analysis", "data"]` |

### 5.4 알림 유형 (notify_on)

팀원별로 관심 있는 변경 유형만 선택하여 설정할 수 있습니다:

| 유형 | 대상 폴더 | 설명 |
|------|-----------|------|
| `analysis` | `analysis/` | 분석 결과 (캠페인 기획, 콘텐츠 스케줄, 행사 기획, 액션 제안, 트렌드) |
| `data` | `data/` | 원본 데이터 (광고 성과 CSV, 블로그 성과 CSV) |
| `definitions` | `definitions/` | 정의 문서 (브랜드 정의서, 용어 정의, KPI 정의) |
| `requirements` | `requirements/` | 요구사항 문서 (로드맵, 유저가이드, 세일즈덱) |

### 5.5 팀원 추가/삭제

- **추가**: `team_members` 배열에 새 객체를 추가합니다.
- **삭제**: 해당 팀원 객체를 배열에서 제거합니다.
- 수정 후 JSON 형식이 올바른지 확인해 주세요 (쉼표, 괄호 등).

---

## 6. 동작 테스트

### 6.1 수동 테스트 (workflow_dispatch)

설정이 완료되면 GitHub Actions에서 수동으로 워크플로우를 실행하여 테스트할 수 있습니다:

1. GitHub 저장소에서 **"Actions"** 탭을 클릭합니다.
2. 좌측에서 **"슬랙 알림 - 마케팅 브레인 업데이트"** 워크플로우를 선택합니다.
3. **"Run workflow"** 버튼을 클릭합니다.
4. 브랜치를 `main`으로 선택하고 **"Run workflow"** 를 클릭합니다.
5. 워크플로우 실행 결과를 확인하고, 슬랙 DM이 수신되는지 확인합니다.

### 6.2 자동 테스트 (push 이벤트)

`main` 브랜치에 `analysis/`, `data/`, `definitions/`, `requirements/` 폴더 내 파일을 push하면 자동으로 알림이 전송됩니다.

```bash
# 테스트용 파일 추가 예시
echo "테스트" > analysis/test-notification.md
git add analysis/test-notification.md
git commit -m "슬랙 알림 테스트"
git push origin main
```

> 테스트 후 불필요한 파일은 삭제해 주세요.

---

## 7. 문제 해결

### 알림이 오지 않는 경우

| 증상 | 확인 사항 |
|------|-----------|
| 워크플로우 자체가 실행되지 않음 | GitHub Actions가 활성화되어 있는지 확인 |
| `SLACK_BOT_TOKEN` 오류 | Secrets에 토큰이 올바르게 등록되었는지 확인 |
| `channel_not_found` 오류 | 슬랙 사용자 ID가 올바른지 확인 (4단계 참고) |
| 특정 팀원만 알림 미수신 | `slack-config.json`의 `notify_on` 설정과 변경 파일 경로가 일치하는지 확인 |
| 봇이 DM을 보낼 수 없음 | 슬랙 앱에 `chat:write` 권한이 있는지 확인 |

### GitHub Actions 로그 확인 방법

1. GitHub 저장소 → **"Actions"** 탭
2. 실행된 워크플로우 클릭
3. **"슬랙 알림 전송"** 단계의 로그를 확인합니다.

### 토큰 재발급이 필요한 경우

1. [https://api.slack.com/apps](https://api.slack.com/apps) 에서 앱을 선택합니다.
2. **"OAuth & Permissions"** 에서 **"Reinstall to Workspace"** 를 클릭합니다.
3. 새로 발급된 토큰을 GitHub Secrets에 업데이트합니다.
