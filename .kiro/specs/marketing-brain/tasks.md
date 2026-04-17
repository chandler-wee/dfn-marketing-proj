# 구현 계획: 마케팅 브레인

## 개요

디파이너리 마케팅팀을 위한 Kiro 워크스페이스 기반 지식 관리 시스템을 구축한다. 슬랙 봇 알림을 최우선으로 구현하고, 문서 저장소 구조, Steering 파일, MCP 서버 연동, 제미나이 API 순으로 진행한다. 각 태스크는 파일 생성/수정 작업으로 구성되며, GitHub Actions 워크플로우(YAML), 셸 스크립트, JSON 설정, 마크다운 Steering 파일을 작성한다.

## Tasks

- [x] 1. 슬랙 봇 알림 시스템 구현
  - [x] 1.1 슬랙 팀원 설정 파일 생성
    - `.github/slack-config.json` 파일 생성
    - `team_members` 배열에 팀원명, `slack_user_id`, `notify_on` 카테고리 배열 포함
    - `notification_defaults` 객체에 `enabled`, `include_commit_link`, `include_file_summary` 설정 포함
    - 초기 팀원 데이터는 플레이스홀더로 작성 (사용자가 실제 슬랙 ID로 교체)
    - _요구사항: 7.1, 7.3_

  - [x] 1.2 슬랙 알림 스크립트 작성
    - `.github/scripts/notify-slack.sh` 셸 스크립트 생성
    - 변경 파일 목록을 입력받아 업데이트 유형 분류 (analysis/, data/, definitions/, requirements/ 경로 기반)
    - 알림 메시지 포맷팅: 업데이트 유형 이모지, 변경 파일 목록, 커밋 메시지, 커밋 링크, 작성자 정보 포함
    - `slack-config.json`에서 팀원 목록 읽어 각 팀원의 `notify_on` 설정에 따라 필터링
    - Slack Web API `chat.postMessage` 호출로 각 팀원에게 DM 전송
    - 에러 처리: SLACK_BOT_TOKEN 미설정 시 안내 메시지 출력, API 호출 실패 시 최대 3회 재시도, 잘못된 사용자 ID는 건너뛰고 로그 기록
    - 변경 파일 없는 경우 알림 생략 처리
    - _요구사항: 7.1, 7.2, 7.3, 7.4_

  - [x] 1.3 GitHub Actions 워크플로우 생성
    - `.github/workflows/slack-notify.yml` 파일 생성
    - 트리거: `push` 이벤트 (main 브랜치), `workflow_dispatch` (수동 테스트용)
    - 변경 파일 목록 추출 단계 포함
    - 슬랙 알림 스크립트 실행 단계 포함
    - `SLACK_BOT_TOKEN`을 GitHub Secrets에서 환경 변수로 전달
    - _요구사항: 7.1, 7.3_

  - [x] 1.4 슬랙 봇 설정 가이드 문서 작성
    - `.github/SLACK_SETUP.md` 파일 생성
    - Slack App 생성 절차, Bot Token 발급 방법, 필요 권한 스코프(`chat:write`, `users:read`) 안내
    - GitHub Secrets에 `SLACK_BOT_TOKEN` 등록 방법 안내
    - 팀원 슬랙 사용자 ID 확인 방법 안내
    - `slack-config.json` 팀원 정보 입력 가이드
    - _요구사항: 7.1, 7.4_

- [ ] 2. 체크포인트 - 슬랙 봇 알림 검증
  - `workflow_dispatch`로 GitHub Actions 수동 실행하여 슬랙 DM 수신 확인
  - 테스트용 파일 push 후 자동 알림 동작 확인
  - 모든 테스트 통과 확인, 문제 발생 시 사용자에게 질문

- [ ] 3. 문서 저장소 구조 구축
  - [ ] 3.1 데이터 폴더 하위 구조 생성
    - `data/ad-performance/.gitkeep` 생성 (광고 성과 CSV 데이터용)
    - `data/blog-performance/.gitkeep` 생성 (블로그 콘텐츠 성과 데이터용)
    - 각 폴더에 `_index.md` 인덱스 파일 생성 (문서명, 유형, 최종 수정일, 요약 테이블 포함)
    - _요구사항: 1.1, 1.3_

  - [ ] 3.2 분석 결과 폴더 하위 구조 생성
    - `analysis/content-schedule/`, `analysis/campaign-plans/`, `analysis/event-plans/`, `analysis/action-proposals/`, `analysis/trends/` 폴더 생성
    - 각 폴더에 `_index.md` 인덱스 파일 생성
    - _요구사항: 1.1, 1.3_

  - [ ] 3.3 정의 및 요구사항 폴더 하위 구조 생성
    - `definitions/brand/`, `definitions/terms/`, `definitions/kpi/` 폴더 생성
    - `requirements/roadmap/`, `requirements/user-guide/`, `requirements/sales-deck/` 폴더 생성
    - 각 폴더에 `_index.md` 인덱스 파일 생성
    - _요구사항: 1.1, 1.3_

  - [ ] 3.4 문서 저장소 README 업데이트
    - 프로젝트 `README.md`에 상세 폴더 구조 설명 추가
    - 각 폴더의 용도와 저장할 문서 유형 안내
    - _요구사항: 1.1, 1.2_

- [ ] 4. Kiro Steering 파일 작성
  - [ ] 4.1 마케팅 브레인 메인 Steering 파일 생성
    - `.kiro/steering/marketing-brain.md` 파일 생성
    - 마케팅 브레인의 전체 컨텍스트, 역할, 문서 구조 안내
    - 문서 추가/수정 시 해당 폴더의 `_index.md` 자동 갱신 가이드
    - 문서 유형 식별 및 적절한 폴더 배치 규칙
    - _요구사항: 1.2, 1.4, 9.2_

  - [ ] 4.2 콘텐츠 스케줄러 Steering 파일 생성
    - `.kiro/steering/content-scheduler.md` 파일 생성
    - 로드맵 문서 분석 → 콘텐츠 발행 후보 일정 생성 가이드
    - 유저가이드 문서 → 콘텐츠화 중요도 우선순위 부여 가이드
    - 스케줄 결과를 `analysis/content-schedule/`에 마크다운으로 저장하는 규칙
    - 로드맵 일정 변경 시 연관 콘텐츠 일정 갱신 가이드
    - _요구사항: 2.1, 2.2, 2.3, 2.4_

  - [ ] 4.3 캠페인 기획기 Steering 파일 생성
    - `.kiro/steering/campaign-planner.md` 파일 생성
    - MCP 서버를 통한 광고 성과 데이터 분석 가이드 (CTR, CPC, 전환율 등)
    - 블로그 성과 상위 콘텐츠 식별 및 광고 소재 추천 가이드
    - 캠페인 제안서 생성 가이드 (타겟 오디언스, 예산 배분, 채널 전략)
    - 결과를 `analysis/campaign-plans/`에 저장하는 규칙
    - _요구사항: 3.1, 3.2, 3.3, 3.4_

  - [ ] 4.4 행사 기획기 Steering 파일 생성
    - `.kiro/steering/event-planner.md` 파일 생성
    - 브랜드 정의서와 세일즈덱 참조하여 행사 세션 주제 제안 가이드
    - 행사 정보 입력 시 세션 주제, 핵심 메시지, 준비 자료 목록 생성 가이드
    - 결과를 `analysis/event-plans/`에 저장하는 규칙
    - _요구사항: 4.1, 4.2, 4.3_

  - [ ] 4.5 액션 제안기 Steering 파일 생성
    - `.kiro/steering/action-advisor.md` 파일 생성
    - 문서 저장소 전체 문서와 데이터를 종합한 마케팅 상황 분석 가이드
    - 단기(1주), 중기(1개월), 장기(분기) 액션 각 최소 2개 제안 가이드
    - 각 액션에 기대 효과, 필요 리소스, 우선순위 명시 규칙
    - 결과를 `analysis/action-proposals/`에 저장하는 규칙
    - _요구사항: 5.1, 5.2, 5.3, 5.4_

  - [ ] 4.6 브랜드 가이드라인 Steering 파일 생성
    - `.kiro/steering/brand-guidelines.md` 파일 생성
    - 브랜드 정의서에서 톤앤매너, 핵심 메시지, 비주얼 가이드라인 추출 규칙
    - 콘텐츠 제안, 캠페인 기획, 행사 기획 시 브랜드 가이드라인 참조 규칙
    - 불일치 발견 시 대안 제시 가이드
    - _요구사항: 9.1, 9.2, 9.3_

- [ ] 5. 체크포인트 - 문서 구조 및 Steering 파일 검증
  - 모든 폴더 구조가 설계대로 생성되었는지 확인
  - 각 Steering 파일이 올바른 경로에 존재하는지 확인
  - 모든 테스트 통과 확인, 문제 발생 시 사용자에게 질문

- [ ] 6. MCP 서버 데이터 분석 환경 구성
  - [ ] 6.1 MCP 서버 분석 가이드 Steering 파일 생성
    - `.kiro/steering/data-analysis.md` 파일 생성
    - data-exploration MCP 서버를 활용한 CSV 분석 가이드 (기본 통계, 컬럼 구조, 데이터 유형)
    - 분석 결과를 테이블/요약 통계 형태로 제공하는 규칙
    - MCP 서버 연결 실패 시 오류 안내 및 수동 분석 가이드 제공 규칙
    - _요구사항: 6.1, 6.2, 6.3, 6.4_

  - [ ] 6.2 샘플 데이터 파일 생성
    - `data/ad-performance/sample-ad-data.csv` 샘플 CSV 생성 (광고 성과 데이터 예시)
    - `data/blog-performance/sample-blog-data.csv` 샘플 CSV 생성 (블로그 성과 데이터 예시)
    - MCP 서버 연동 테스트 및 팀원 온보딩용
    - _요구사항: 6.1, 6.2_

- [ ] 7. 제미나이 API 연동 설정
  - [ ] 7.1 제미나이 MCP 서버 설정 추가
    - `.kiro/settings/mcp.json`에 Gemini MCP 서버 설정 추가
    - `GEMINI_API_KEY` 환경 변수 참조 설정
    - _요구사항: 8.1, 8.2_

  - [ ] 7.2 제미나이 API 활용 Steering 파일 생성
    - `.kiro/steering/gemini-explorer.md` 파일 생성
    - 외부 마케팅 트렌드 탐색 가이드 (키워드 기반)
    - 경쟁사 공개 마케팅 활동 분석 가이드
    - 외부 정보와 내부 데이터 연계 인사이트 도출 가이드
    - 결과를 `analysis/trends/`에 저장하는 규칙
    - API 호출 실패 시 마지막 성공 결과 대안 제공 규칙
    - _요구사항: 8.1, 8.2, 8.3, 8.4, 8.5_

- [ ] 8. 통합 및 마무리
  - [ ] 8.1 .gitignore 업데이트
    - 필요한 JSON 파일 예외 규칙 확인 및 보완
    - 민감 정보 파일 제외 규칙 확인
    - _요구사항: 1.1_

  - [ ] 8.2 프로젝트 README 최종 업데이트
    - 마케팅 브레인 전체 기능 소개 추가
    - 슬랙 봇 설정 안내 링크 추가
    - MCP 서버 및 제미나이 API 설정 안내 추가
    - Steering 파일 목록 및 용도 안내 추가
    - _요구사항: 1.1_

- [ ] 9. 최종 체크포인트 - 전체 시스템 검증
  - 슬랙 봇 알림이 정상 동작하는지 최종 확인
  - 모든 폴더 구조, Steering 파일, 설정 파일이 올바르게 배치되었는지 확인
  - 모든 테스트 통과 확인, 문제 발생 시 사용자에게 질문

## 참고

- `*` 표시된 선택적 태스크는 없음 (이 프로젝트는 PBT가 적합하지 않으므로 생략)
- 각 태스크는 특정 요구사항을 참조하여 추적 가능
- 체크포인트에서 점진적 검증 수행
- 슬랙 봇 알림(태스크 1~2)을 최우선으로 구현하고, 나머지는 순차 진행
