---
inclusion: auto
---

# 문서 입력 자동 변환 규칙

사용자가 문서를 첨부하거나, 문서 링크를 제공하거나, 디렉토리에 원본 파일을 넣으면 다음 규칙을 자동으로 적용한다.

## 자동 변환 흐름

1. 문서를 수신한다 (첨부 파일, URL 링크, 로컬 파일 경로)
2. 문서 유형을 판별한다 (PDF, Word, Excel, PPT, HTML 등)
3. 적절한 도구로 마크다운 변환을 수행한다
4. 변환된 마크다운을 적절한 폴더에 저장한다
5. 해당 폴더의 `_index.md`에 문서 정보를 추가한다

## PDF 변환 도구: opendataloader-pdf (필수)

PDF는 반드시 `opendataloader-pdf`를 사용한다. markitdown으로 대체하지 않는다.

### 실행 전 사전 확인

Java가 필요하다. macOS에서 Homebrew로 설치한 경우 PATH에 자동으로 잡히지 않을 수 있으므로 아래와 같이 명시적으로 지정한다:

```bash
export JAVA_HOME=/opt/homebrew/opt/openjdk
export PATH="/opt/homebrew/opt/openjdk/bin:$PATH"
```

### 기본 변환

```bash
JAVA_HOME=/opt/homebrew/opt/openjdk PATH="/opt/homebrew/opt/openjdk/bin:$PATH" \
  uvx opendataloader-pdf input.pdf --output-dir ./output/ --format markdown
```

### 한국어 스캔 PDF (OCR 필요 시)

```bash
JAVA_HOME=/opt/homebrew/opt/openjdk PATH="/opt/homebrew/opt/openjdk/bin:$PATH" \
  uvx opendataloader-pdf-hybrid --port 5002 --force-ocr --ocr-lang "ko,en"

JAVA_HOME=/opt/homebrew/opt/openjdk PATH="/opt/homebrew/opt/openjdk/bin:$PATH" \
  uvx opendataloader-pdf --hybrid docling-fast input.pdf
```

### Tagged PDF 구조 활용

```bash
JAVA_HOME=/opt/homebrew/opt/openjdk PATH="/opt/homebrew/opt/openjdk/bin:$PATH" \
  uvx opendataloader-pdf input.pdf --use-struct-tree
```

### 오류 발생 시 처리 절차

markitdown으로 바로 대체하지 않는다. 아래 순서로 오류를 진단하고 해결한다:

1. Java 미설치/미인식 오류 (`Unable to locate a Java Runtime`)
   - `java -version` 으로 확인
   - 미설치: `brew install openjdk`
   - 설치됐지만 미인식: `JAVA_HOME=/opt/homebrew/opt/openjdk` 명시적 지정

2. 변환 결과 품질 문제 (텍스트 깨짐, 테이블 누락)
   - `--use-struct-tree` 옵션 추가 시도
   - 스캔 PDF인 경우 hybrid 모드 + OCR 시도
   - 한국어 깨짐: `--ocr-lang "ko,en"` 추가

3. 대용량 PDF (100페이지 이상)
   - `--pages 1-50` 등 페이지 범위 분할 처리

4. 위 모든 방법 실패 시
   - 사용자에게 오류 내용과 시도한 방법을 보고하고 다음 단계를 안내

## PDF 외 문서 (Word, Excel, PPT 등) → markitdown MCP 서버

markitdown MCP 서버의 `convert_to_markdown` 도구를 사용한다.
지원 형식: Word(.docx), Excel(.xlsx), PowerPoint(.pptx), HTML, 이미지 등

파일 URI 형식: `file:///절대경로/파일명.docx`

## URL 콘텐츠 → markitdown MCP 서버

웹 페이지 URL이 입력되면 markitdown MCP 서버로 콘텐츠를 마크다운으로 변환한다.

- 블로그 포스트, 뉴스 기사, 인사이트 페이지 등 모든 `https://` URL 지원
- URI 형식: URL을 그대로 사용 (예: `https://www.dfinery.io/post/insight-brand-message`)
- 변환 후 내용을 분석하여 적절한 폴더에 저장

URL 저장 위치 판별:
- 디파이너리 블로그/인사이트 포스트 → `data/blog-performance/` 또는 `analysis/`
- 경쟁사 마케팅 콘텐츠 → `analysis/trends/`
- 외부 마케팅 트렌드 기사 → `analysis/trends/`
- 제품/기능 관련 페이지 → `requirements/` 하위 적절한 폴더

## API 응답 콘텐츠

API로 받은 JSON 또는 텍스트 데이터가 입력되면:
1. 내용을 파악하여 적절한 마크다운 구조로 변환
2. 데이터 유형에 맞는 폴더에 저장

## 저장 위치 판별 규칙

| 문서 내용/유형 | 저장 위치 |
|---|---|
| 광고 성과, 캠페인 지표, CTR/CPC/전환율 | data/ad-performance/ |
| 블로그 방문자, 콘텐츠 성과 | data/blog-performance/ |
| 제품 업데이트 일정, 로드맵 | requirements/roadmap/ |
| 사용법, 가이드, 튜토리얼 | requirements/user-guide/ |
| 영업 자료, 프레젠테이션 | requirements/sales-deck/ |
| 브랜드 톤앤매너, 비주얼 가이드 | definitions/brand/ |
| 마케팅 용어, KPI 정의 | definitions/terms/ 또는 definitions/kpi/ |
| 분석 결과, 인사이트 보고서 | analysis/ 하위 적절한 폴더 |

## 파일 명명 규칙

- 형식: `{내용요약}.md` (예: `2026-Q1-광고성과-분석.md`)
- 원본 파일명을 마크다운 파일 상단에 메타데이터로 기록

## 변환 후 마크다운 상단 메타데이터

```markdown
---
원본파일: {원본 파일명 또는 URL}
변환일: {YYYY-MM-DD}
문서유형: {광고성과/로드맵/유저가이드/브랜드정의서/세일즈덱/블로그성과/기타}
---
```
