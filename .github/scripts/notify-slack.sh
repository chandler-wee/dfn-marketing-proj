#!/usr/bin/env bash
# 슬랙 알림 스크립트 - 마케팅 브레인 업데이트 알림을 팀원에게 DM으로 전송
# 환경 변수:
#   SLACK_BOT_TOKEN  - Slack Bot OAuth Token (xoxb-...)
#   CHANGED_FILES    - 변경 파일 목록 (줄바꿈 구분)
#   COMMIT_MESSAGE   - 커밋 메시지
#   COMMIT_URL       - 커밋 링크 URL
#   COMMIT_AUTHOR    - 커밋 작성자

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/../slack-config.json"
MAX_RETRIES=3

# ─── 유틸리티 함수 ───

log_info()  { echo "[INFO]  $*"; }
log_warn()  { echo "[WARN]  $*"; }
log_error() { echo "[ERROR] $*" >&2; }

# ─── 사전 검증 ───

if [[ -z "${SLACK_BOT_TOKEN:-}" ]]; then
  log_error "SLACK_BOT_TOKEN 환경 변수가 설정되지 않았습니다."
  log_error "GitHub 저장소 Settings > Secrets에 SLACK_BOT_TOKEN을 등록해 주세요."
  exit 1
fi

if [[ ! -f "$CONFIG_FILE" ]]; then
  log_error "슬랙 설정 파일을 찾을 수 없습니다: $CONFIG_FILE"
  exit 1
fi

# jq 필요
if ! command -v jq &>/dev/null; then
  log_error "jq가 설치되어 있지 않습니다. GitHub Actions 러너에 jq를 설치해 주세요."
  exit 1
fi

# ─── 변경 파일 파싱 ───

CHANGED_FILES="${CHANGED_FILES:-}"

if [[ -z "$CHANGED_FILES" ]]; then
  log_info "변경된 파일이 없습니다. 알림을 생략합니다."
  exit 0
fi

# ─── 업데이트 유형 분류 ───

# 변경 파일 경로를 기반으로 업데이트 유형을 분류한다.
# 반환: 유형 목록 (중복 제거, 줄바꿈 구분)
classify_change_types() {
  local files="$1"
  local types=()

  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    case "$file" in
      analysis/*)     types+=("analysis") ;;
      data/*)         types+=("data") ;;
      definitions/*)  types+=("definitions") ;;
      requirements/*) types+=("requirements") ;;
    esac
  done <<< "$files"

  # 중복 제거 후 반환 (빈 배열 처리)
  if (( ${#types[@]} == 0 )); then
    return
  fi
  printf '%s\n' "${types[@]}" | sort -u
}

# 유형 코드를 한국어 라벨과 이모지로 변환
get_type_label() {
  case "$1" in
    analysis)     echo "📊 분석 결과" ;;
    data)         echo "📈 데이터" ;;
    definitions)  echo "📖 정의" ;;
    requirements) echo "📋 요구사항" ;;
    *)            echo "📁 기타" ;;
  esac
}

# ─── 변경 유형 및 파일 목록 수집 ───

CHANGE_TYPES=$(classify_change_types "$CHANGED_FILES")

if [[ -z "$CHANGE_TYPES" ]]; then
  log_info "알림 대상 경로(analysis/, data/, definitions/, requirements/)에 해당하는 변경 파일이 없습니다. 알림을 생략합니다."
  exit 0
fi

# 변경 유형 라벨 목록 생성
TYPE_LABELS=""
while IFS= read -r t; do
  [[ -z "$t" ]] && continue
  TYPE_LABELS="${TYPE_LABELS}$(get_type_label "$t"), "
done <<< "$CHANGE_TYPES"
TYPE_LABELS="${TYPE_LABELS%, }"  # 마지막 쉼표 제거

# 변경 파일 목록 포맷팅 (알림 대상 경로만)
FILE_LIST=""
while IFS= read -r file; do
  [[ -z "$file" ]] && continue
  case "$file" in
    analysis/*|data/*|definitions/*|requirements/*)
      FILE_LIST="${FILE_LIST}  - ${file}\n"
      ;;
  esac
done <<< "$CHANGED_FILES"

# ─── 알림 메시지 생성 ───

COMMIT_MSG_SAFE="${COMMIT_MESSAGE:-업데이트 내용 없음}"
COMMIT_URL_SAFE="${COMMIT_URL:-#}"
COMMIT_AUTHOR_SAFE="${COMMIT_AUTHOR:-알 수 없음}"

# 줄바꿈을 포함한 실제 텍스트 생성
MESSAGE=$(printf '📢 *마케팅 브레인 업데이트*\n\n💬 %s\n\n📁 영역: %s\n👤 작성자: @%s\n🔗 <%s|상세 보기>' \
  "$COMMIT_MSG_SAFE" "$TYPE_LABELS" "$COMMIT_AUTHOR_SAFE" "$COMMIT_URL_SAFE")

# ─── Slack API 호출 (재시도 포함) ───

# chat.postMessage로 DM 전송
# $1: slack_user_id
# 반환: 0=성공, 1=실패
send_slack_dm() {
  local user_id="$1"
  local payload

  payload=$(jq -n \
    --arg channel "$user_id" \
    --arg text "$MESSAGE" \
    '{channel: $channel, text: $text, mrkdwn: true}')

  local attempt=0
  while (( attempt < MAX_RETRIES )); do
    attempt=$((attempt + 1))

    local http_response
    http_response=$(curl -s -w "\n%{http_code}" \
      -X POST "https://slack.com/api/chat.postMessage" \
      -H "Authorization: Bearer ${SLACK_BOT_TOKEN}" \
      -H "Content-Type: application/json; charset=utf-8" \
      -d "$payload" 2>/dev/null) || true

    local body http_code
    body=$(echo "$http_response" | sed '$d')
    http_code=$(echo "$http_response" | tail -1)

    # HTTP 레벨 성공 확인
    if [[ "$http_code" != "200" ]]; then
      log_warn "Slack API HTTP 오류 (사용자: ${user_id}, 시도: ${attempt}/${MAX_RETRIES}, HTTP: ${http_code})"
      sleep 2
      continue
    fi

    # Slack API 응답 ok 필드 확인
    local ok
    ok=$(echo "$body" | jq -r '.ok // false')
    if [[ "$ok" == "true" ]]; then
      return 0
    fi

    local error
    error=$(echo "$body" | jq -r '.error // "unknown"')

    # 잘못된 사용자 ID인 경우 재시도 불필요
    if [[ "$error" == "channel_not_found" || "$error" == "user_not_found" || "$error" == "invalid_auth" ]]; then
      log_warn "Slack API 오류 (사용자: ${user_id}): ${error} — 건너뜁니다."
      return 1
    fi

    log_warn "Slack API 오류 (사용자: ${user_id}, 시도: ${attempt}/${MAX_RETRIES}): ${error}"
    sleep 2
  done

  log_error "Slack DM 전송 실패 (사용자: ${user_id}) — ${MAX_RETRIES}회 재시도 후 포기"
  return 1
}

# ─── 팀원별 알림 전송 ───

TOTAL_MEMBERS=$(jq '.team_members | length' "$CONFIG_FILE")
SENT=0
SKIPPED=0
FAILED=0

for (( i=0; i<TOTAL_MEMBERS; i++ )); do
  MEMBER_NAME=$(jq -r ".team_members[$i].name" "$CONFIG_FILE")
  MEMBER_ID=$(jq -r ".team_members[$i].slack_user_id" "$CONFIG_FILE")
  MEMBER_NOTIFY_ON=$(jq -r ".team_members[$i].notify_on[]" "$CONFIG_FILE")

  # 사용자 ID 유효성 기본 검사
  if [[ -z "$MEMBER_ID" || "$MEMBER_ID" == "null" ]]; then
    log_warn "팀원 '${MEMBER_NAME}'의 slack_user_id가 비어 있습니다. 건너뜁니다."
    SKIPPED=$((SKIPPED + 1))
    continue
  fi

  # notify_on 필터링: 변경 유형 중 하나라도 팀원의 notify_on에 포함되면 전송
  should_notify=false
  while IFS= read -r ct; do
    [[ -z "$ct" ]] && continue
    if echo "$MEMBER_NOTIFY_ON" | grep -qw "$ct"; then
      should_notify=true
      break
    fi
  done <<< "$CHANGE_TYPES"

  if [[ "$should_notify" != "true" ]]; then
    log_info "팀원 '${MEMBER_NAME}'은(는) 이 변경 유형에 대한 알림 대상이 아닙니다. 건너뜁니다."
    SKIPPED=$((SKIPPED + 1))
    continue
  fi

  # DM 전송
  if send_slack_dm "$MEMBER_ID"; then
    log_info "✅ 팀원 '${MEMBER_NAME}' (${MEMBER_ID})에게 알림 전송 완료"
    SENT=$((SENT + 1))
  else
    log_warn "❌ 팀원 '${MEMBER_NAME}' (${MEMBER_ID})에게 알림 전송 실패"
    FAILED=$((FAILED + 1))
  fi
done

# ─── 결과 요약 ───

log_info "알림 전송 완료 — 성공: ${SENT}, 건너뜀: ${SKIPPED}, 실패: ${FAILED}"

if (( FAILED > 0 )); then
  log_warn "일부 팀원에게 알림 전송에 실패했습니다. 위 로그를 확인해 주세요."
fi
