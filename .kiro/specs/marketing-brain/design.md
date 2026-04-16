# 기술 설계 문서: 마케팅 브레인

## 개요

마케팅 브레인은 디파이너리 마케팅팀을 위한 Kiro 워크스페이스 기반 지식 관리 및 분석 시스템이다. 기존 코드 개발 프로젝트가 아닌, Kiro의 AI 기능과 외부 서비스(슬랙 봇, 제미나이 API, MCP 서버)를 결합하여 마케팅 문서 통합 관리, 데이터 분석, 자동 알림, 콘텐츠 기획을 지원한다.

구현 우선순위는 다음과 같다:
1. **슬랙 봇 알림** (요구사항 7) — Git 저장소 업데이트 시 팀원 슬랙 DM 알림
2. 문서 통합 관리 (요구사항 1) — 폴더 구조 및 인덱스 체계
3. MCP 서버 데이터 분석 (요구사항 6) — CSV 데이터 분석
4. 콘텐츠 스케줄링 / 캠페인 기획 / 행사 기획 / 액션 제안 (요구사항 2~5)
5. 제미나이 API 외부 탐색 (요구사항 8)
6. 브랜드 가이드라인 준수 (요구사항 9)

## 아키텍처

시스템은 크게 4개 레이어로 구성된다.

```mermaid
graph TB
    subgraph "외부 서비스"
        SLACK[Slack API]
        GEMINI[Gemini API]
        GITHUB[GitHub Actions]
    end

    subgraph "자동화 레이어"
        GHA[GitHub Actions 워크플로우]
        SLACKBOT[슬랙 봇 스크립트]
    end

    subgraph "Kiro 워크스페이스"
        MCP[data-exploration MCP 서버]
        KIRO_AI[Kiro AI 어시스턴트]
        STEERING[Steering 파일]
    end

    subgraph "데이터 레이어"
        DATA[data/ - CSV 원본 데이터]
        ANALYSIS[analysis/ - 분석 결과]
        DEFS[definitions/ - 용어 정의]
        REQS[requirements/ - 요구사항]
        BRAND[definitions/brand/ - 브랜드 정의서]
    end

    GITHUB --> GHA
    GHA --> SLACKBOT
    SLACKBOT --> SLACK
    KIRO_AI --> MCP
    KIRO_AI --> GEMINI
    KIRO_AI --> STEERING
    MCP --> DATA
    KIRO_AI --> ANALYSIS
    KIRO_AI --> DEFS
    KIRO_AI --> REQS
    KIRO_AI --> BRAND
```

### 설계 결정 사항

1. **슬랙 알림은 GitHub Actions 기반으로 구현**: Git push 이벤트를 트리거로 사용하여 별도 서버 없이 자동화. 워크스페이스 자체에 서버를 운영하지 않으므로 GitHub Actions가 가장 적합한 이벤트 소스이다.
2. **콘텐츠 분석/기획은 Kiro AI + Steering 파일로 구현**: 별도 코드 없이 Kiro의 AI 기능과 프롬프트 가이드(Steering)를 활용하여 분석 및 제안을 수행한다.
3. **데이터 분석은 기존 MCP 서버 활용**: 이미 설정된 data-exploration MCP 서버를 그대로 사용한다.
4. **제미나이 API는 MCP 서버로 연동**: Gemini API를 MCP 서버로 래핑하여 Kiro 워크스페이스에서 직접 호출 가능하게 한다.

## 컴포넌트 및 인터페이스

### 1. 슬랙 봇 알림 시스템 (최우선 구현)

슬랙 봇 알림은 GitHub Actions 워크플로우와 슬랙 API를 결합하여 구현한다.

```mermaid
sequenceDiagram
    participant DEV as 팀원
    participant GIT as GitHub 저장소
    participant GHA as GitHub Actions
    participant SLACK as Slack API

    DEV->>GIT: git push (문서 추가/수정)
    GIT->>GHA: push 이벤트 트리거
    GHA->>GHA: 변경 파일 분석 (경로, 유형)
    GHA->>GHA: 알림 메시지 생성
    GHA->>SLACK: Slack API로 DM 전송
    SLACK->>DEV: 슬랙 DM 수신
```

#### 구성 요소

- **GitHub Actions 워크플로우** (`.github/workflows/slack-notify.yml`)
  - 트리거: `push` 이벤트 (main 브랜치)
  - 변경 파일 경로 분석하여 업데이트 유형 판별
  - 슬랙 메시지 포맷팅 및 전송

- **슬랙 알림 스크립트** (`.github/scripts/notify-slack.sh` 또는 `.github/scripts/notify-slack.js`)
  - 변경 파일 목록에서 업데이트 유형 추출 (분석 결과, 데이터, 정의, 요구사항)
  - 알림 메시지 구성 (업데이트 유형, 요약, 커밋 링크)
  - Slack Web API `chat.postMessage`로 각 팀원에게 DM 전송

- **팀원 설정 파일** (`.github/slack-config.json`)
  - 알림 대상 팀원의 슬랙 사용자 ID 목록
  - 팀원별 알림 선호도 설정 (선택적)

#### 슬랙 봇 설정 요구사항

- Slack App 생성 및 Bot Token 발급 (`xoxb-` 토큰)
- 필요 권한 스코프: `chat:write`, `users:read`
- GitHub 저장소 Secrets에 `SLACK_BOT_TOKEN` 등록
- 팀원 슬랙 사용자 ID 수집 및 설정 파일 작성

### 2. 문서 저장소 구조

```
data/
  ad-performance/       # 광고 성과 CSV 데이터
  blog-performance/     # 블로그 콘텐츠 성과 데이터
analysis/
  content-schedule/     # 콘텐츠 스케줄 결과
  campaign-plans/       # 캠페인 기획 결과
  event-plans/          # 행사 기획 결과
  action-proposals/     # 액션 제안 결과
  trends/               # 외부 트렌드 탐색 결과
definitions/
  brand/                # 브랜드 정의서, 톤앤매너
  terms/                # 마케팅 용어 정의
  kpi/                  # KPI 정의
requirements/
  roadmap/              # 업데이트 예정 로드맵
  user-guide/           # 유저가이드
  sales-deck/           # 세일즈덱
```

#### 문서 인덱스

각 주요 폴더에 `_index.md` 파일을 유지하여 해당 폴더 내 문서 목록, 유형, 최종 수정일, 요약을 기록한다. Kiro AI가 문서 추가/수정 시 인덱스를 자동 갱신하도록 Steering 파일에서 가이드한다.

### 3. Kiro Steering 파일

Kiro AI의 동작을 가이드하는 Steering 파일을 `.kiro/steering/` 폴더에 배치한다.

- **`marketing-brain.md`**: 마케팅 브레인의 전체 컨텍스트, 역할, 문서 구조 안내
- **`content-scheduler.md`**: 콘텐츠 스케줄링 수행 시 참조할 가이드라인
- **`campaign-planner.md`**: 캠페인 기획 수행 시 참조할 가이드라인
- **`event-planner.md`**: 행사 기획 수행 시 참조할 가이드라인
- **`action-advisor.md`**: 마케팅 액션 제안 시 참조할 가이드라인
- **`brand-guidelines.md`**: 브랜드 가이드라인 준수 규칙

### 4. MCP 서버 연동

이미 설정된 `data-exploration` MCP 서버를 활용한다. 추가 설정 없이 Kiro에서 `data/` 폴더의 CSV 파일을 분석할 수 있다.

### 5. 제미나이 API 연동

Gemini API를 MCP 서버로 래핑하여 Kiro 워크스페이스에서 호출한다.

- `.kiro/settings/mcp.json`에 Gemini MCP 서버 설정 추가
- 환경 변수로 `GEMINI_API_KEY` 관리
- 트렌드 탐색, 경쟁사 분석 요청 시 Kiro AI가 MCP 서버를 통해 Gemini API 호출

## 데이터 모델

### 슬랙 알림 설정 (`slack-config.json`)

```json
{
  "team_members": [
    {
      "name": "팀원명",
      "slack_user_id": "U0XXXXXXX",
      "notify_on": ["analysis", "data", "definitions", "requirements"]
    }
  ],
  "notification_defaults": {
    "enabled": true,
    "include_commit_link": true,
    "include_file_summary": true
  }
}
```

### 문서 인덱스 (`_index.md`)

```markdown
# 문서 인덱스

| 문서명 | 유형 | 최종 수정일 | 요약 |
|--------|------|-------------|------|
| q1-ad-report.csv | 광고 성과 | 2025-01-15 | Q1 광고 성과 데이터 |
| blog-metrics.csv | 블로그 성과 | 2025-01-10 | 블로그 콘텐츠 성과 지표 |
```

### 콘텐츠 스케줄 (`content-schedule.md`)

```markdown
# 콘텐츠 발행 스케줄

| 업데이트 항목 | 콘텐츠 유형 | 발행 예정일 | 우선순위 | 상태 |
|---------------|-------------|-------------|----------|------|
| 신규 기능 A | 블로그 포스트 | 2025-02-01 | 높음 | 대기 |
| UI 개선 B | 유저가이드 업데이트 | 2025-02-05 | 중간 | 대기 |
```

### GitHub Actions 워크플로우 알림 메시지 포맷

```
📢 마케팅 브레인 업데이트

📁 변경 유형: 분석 결과
📝 변경 파일:
  - analysis/campaign-plans/q1-campaign.md (추가)
  - analysis/campaign-plans/q1-campaign.md (수정)

💬 커밋 메시지: Q1 캠페인 기획 초안 작성
🔗 커밋 링크: https://github.com/chandler-wee/dfn-marketing-proj/commit/abc123

👤 작성자: @팀원명
```


## 에러 처리

### 슬랙 봇 알림

| 에러 상황 | 처리 방법 |
|-----------|-----------|
| `SLACK_BOT_TOKEN` 미설정 | GitHub Actions 실행 실패, 에러 로그에 토큰 미설정 안내 출력 |
| 슬랙 API 호출 실패 (네트워크) | 최대 3회 재시도 후 실패 시 GitHub Actions 로그에 기록 |
| 잘못된 슬랙 사용자 ID | 해당 사용자 건너뛰고 나머지 팀원에게 전송, 실패 사용자 로그 기록 |
| `slack-config.json` 파싱 실패 | 워크플로우 실패, 설정 파일 형식 오류 안내 |
| 변경 파일 없음 (빈 push) | 알림 전송 생략, 정상 종료 |

### MCP 서버

| 에러 상황 | 처리 방법 |
|-----------|-----------|
| MCP 서버 연결 실패 | Kiro에서 오류 메시지 표시, 수동 분석 가이드 제공 (요구사항 6.4) |
| CSV 파일 형식 오류 | 파싱 가능한 범위까지 분석, 오류 행 번호 안내 |
| 빈 데이터 파일 | "데이터 없음" 메시지 반환 |

### 제미나이 API

| 에러 상황 | 처리 방법 |
|-----------|-----------|
| API 키 미설정 | 오류 메시지 표시, API 키 설정 가이드 제공 |
| API 호출 실패 | 마지막 성공 탐색 결과를 대안으로 제공 (요구사항 8.5) |
| 응답 형식 오류 | 원본 응답 로그 기록, 재시도 안내 |

### 문서 관리

| 에러 상황 | 처리 방법 |
|-----------|-----------|
| 인덱스 파일 손상 | 폴더 내 파일 목록 기반으로 인덱스 재생성 |
| 중복 문서명 | 날짜 접미사 추가하여 구분 |
| 지원하지 않는 파일 형식 | 해당 파일 건너뛰고 지원 형식 안내 |

## 테스팅 전략

### PBT 미적용 사유

이 프로젝트는 Property-Based Testing이 적합하지 않다. 이유는 다음과 같다:

1. **코드 개발 프로젝트가 아님**: Kiro 워크스페이스, Steering 파일, GitHub Actions 워크플로우, JSON 설정 파일로 구성된 시스템이다.
2. **외부 서비스 연동 중심**: 슬랙 API, 제미나이 API, MCP 서버 등 외부 서비스 호출이 핵심이며, 순수 함수 로직이 거의 없다.
3. **IaC/설정 성격**: GitHub Actions 워크플로우(YAML)는 인프라 설정에 해당하며, Steering 파일은 프롬프트 가이드이다.
4. **입력 공간이 제한적**: 알림 대상 팀원 수, 변경 파일 경로 등 입력이 제한적이어서 100회 이상 반복 테스트의 가치가 낮다.

### 테스트 접근 방식

#### 1. 슬랙 봇 알림 (최우선)

- **스모크 테스트**: GitHub Actions 워크플로우가 정상 트리거되는지 확인
  - `workflow_dispatch`로 수동 실행하여 슬랙 DM 수신 확인
  - `SLACK_BOT_TOKEN` 유효성 검증
- **통합 테스트**: 실제 push 이벤트 후 슬랙 DM 수신 확인 (1~2회)
  - 테스트용 파일 push → 슬랙 DM 수신 확인
  - 변경 파일 경로별 업데이트 유형 분류 확인
- **에러 케이스 테스트**: 잘못된 토큰, 잘못된 사용자 ID로 실행하여 에러 처리 확인

#### 2. 문서 저장소 구조

- **수동 검증**: 폴더 구조가 설계대로 생성되었는지 확인
- **인덱스 검증**: 문서 추가 후 `_index.md`가 올바르게 갱신되는지 확인

#### 3. MCP 서버 데이터 분석

- **스모크 테스트**: MCP 서버 연결 상태 확인
- **예제 기반 테스트**: 샘플 CSV 파일로 기본 통계 분석 결과 확인 (2~3개 시나리오)

#### 4. 제미나이 API 연동

- **스모크 테스트**: API 키 유효성 및 연결 상태 확인
- **예제 기반 테스트**: 샘플 키워드로 트렌드 탐색 결과 확인

#### 5. Steering 파일 검증

- **수동 검증**: 각 Steering 파일이 Kiro AI의 동작을 올바르게 가이드하는지 확인
- **시나리오 테스트**: 콘텐츠 스케줄링, 캠페인 기획 등 각 기능별 시나리오 실행 후 결과물 품질 확인

### 테스트 우선순위

| 우선순위 | 대상 | 테스트 유형 | 설명 |
|----------|------|-------------|------|
| 1 | 슬랙 봇 알림 | 스모크 + 통합 | GitHub Actions → 슬랙 DM 전체 흐름 |
| 2 | MCP 서버 분석 | 스모크 + 예제 | CSV 분석 정상 동작 |
| 3 | 문서 저장소 | 수동 검증 | 폴더 구조 및 인덱스 |
| 4 | 제미나이 API | 스모크 + 예제 | API 연동 정상 동작 |
| 5 | Steering 파일 | 시나리오 | AI 가이드 품질 |
