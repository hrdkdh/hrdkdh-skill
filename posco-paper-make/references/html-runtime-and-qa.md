# HTML 뷰어 런타임, 인쇄 규격 및 품질 검수 (Runtime & QA)

포스코 페이퍼 보고서 HTML은 **인터넷·CDN 없이 사내망·로컬 파일(`file://`)·이메일 첨부 환경에서 단독 실행**되어야 하며, 화면 발표(슬라이드 보기), 문서 검토(연속 스크롤 보기), A4 가로 PDF 출력의 3가지 사용 방식을 모두 지원한다.

---

## 1. 단일 파일 HTML 뷰어 기능 요구사항

[assets/template.html](../assets/template.html)에 기본 구현되어 있으며, 보고서 생성 시 아래 기능을 유지한다.

1. **고정 A4 가로 캔버스 스케일링 (`1040 × 720`)**:
   - 슬라이드 보기 모드(기본)에서는 `.stage`가 뷰포트 중앙에 배치되고, JS가 `Math.min((vw - padX) / 1040, (vh - padY) / 720)`로 `--deck-scale`을 실시간 계산해 어떤 해상도(1920×1080, 노트북, 태블릿, 모바일)에서도 레이아웃이 깨지지 않게 비율 유지 축소·확대한다.
   - 리플로우로 글자 위치를 망가뜨리지 않는다.
2. **슬라이드 보기 ↔ 연속 보기(Paper Mode) 전환**:
   - 경영진·실무자가 보고서를 위아래로 훑어 읽거나 검토할 수 있도록 `V` 키 또는 하단 툴바의 `연속보기` 버튼으로 `body.mode-paper` 전환을 지원한다.
   - 연속 보기에서는 모든 `.slide`가 세로로 나열되며, 화면 폭이 `1040px`보다 좁으면 자동 축소된다.
3. **키보드·마우스·터치 탐색**:
   - `ArrowRight` / `PageDown` / `Space`: 다음 슬라이드
   - `ArrowLeft` / `PageUp`: 이전 슬라이드
   - `Home` / `End`: 첫 슬라이드(표지) / 마지막 슬라이드
   - `F`: 전체화면 토글
   - `G`: 슬라이드 전체 목차/썸네일 점프 오버레이 토글
   - `V`: 슬라이드 보기 ↔ 연속 보기 전환
   - `Escape`: 목차 오버레이 닫기 또는 전체화면 종료
   - 모바일 가로 스와이프(`touchstart` / `touchend`, 임계치 `45px`) 지원
   - 해시 URL(`#slide-1`, `#slide-4`) 동기화로 특정 페이지 직접 공유·새로고침 복원 지원
4. **표지 목차 및 본문↔첨부 상호 이동**:
   - 표지의 `Ⅰ.`, `Ⅱ.`, `Ⅲ.`, `[첨부]` 항목 클릭 시 해당 슬라이드로 이동한다.
   - 본문 슬라이드의 `첨부N →` 버튼(`.jump-btn`) 클릭 시 해당 첨부 슬라이드로 이동하면서 직전 본문 슬라이드 번호를 기억한다.
   - 첨부 슬라이드 우상단의 `← 본문` 버튼(`.return-btn`) 클릭 시 기억해 둔 본문 슬라이드(없으면 기본 지정 본문 슬라이드)로 복귀한다.
5. **절제된 툴바 노출**:
   - 슬라이드 보기에서 하단 컨트롤 바는 평소 반투명/최소화 상태로 본문 가독성을 방해하지 않으며, 마우스 호버 또는 키보드 포커스 시 선명하게 드러난다.

---

## 2. A4 가로 인쇄 / PDF 저장 규격 (`@media print`)

브라우저 인쇄(`Ctrl+P` / `Cmd+P` → PDF로 저장)에서 바로 포스코 출력물 품질이 나오도록 아래 규칙을 유지한다.

```css
@page {
  size: 1040px 720px; /* 포스코 PPTX A4 가로 실측 판형 27.52 × 19.05 cm와 1:1 일치 */
  margin: 0;
}

@media print {
  * {
    -webkit-print-color-adjust: exact !important;
    print-color-adjust: exact !important;
  }
  html, body, body.mode-paper {
    width: 1040px !important;
    height: auto !important;
    background: #ffffff !important;
    margin: 0 !important;
    padding: 0 !important;
    overflow: visible !important;
  }
  .toolbar, .overview-modal, .jump-btn, .return-btn {
    display: none !important;
  }
  .stage, .deck {
    position: static !important;
    display: block !important;
    transform: none !important;
    width: 1040px !important;
    height: auto !important;
    padding: 0 !important;
  }
  .slide, .slide-inner {
    position: relative !important;
    display: block !important;
    width: 1040px !important;
    height: 720px !important;
    transform: none !important;
    margin: 0 !important;
    overflow: hidden !important;
  }
  .slide {
    break-after: page;
    page-break-after: always;
    break-inside: avoid;
  }
  .slide:last-child {
    break-after: auto;
    page-break-after: auto;
  }
}
```

- `@page { size: 1040px 720px; margin: 0; }`은 포스코 PPTX A4 가로 슬라이드 실측 크기(`27.52 × 19.05 cm`)와 1:1 일치하므로 PDF 저장 시 여백·잘림 없이 슬라이드 전폭이 정확히 1쪽으로 출력되며, 실물 A4 용지 인쇄 시 프린터의 `용지에 맞춤` 옵션과 완벽히 호환된다.

---

## 3. 생성 후 최종 품질 검수 체크리스트 (QA)

HTML을 완성한 뒤 반드시 아래 10개 항목을 점검한다. 브라우저 렌더링 도구가 있으면 실제 렌더링 스크린샷과 DOM 치수 측정으로 검증하고, 도구가 없으면 코드 수준 검증과 미검증 범위를 명시한다.

### 시각·레이아웃 검증 (브라우저 측정 기준)
1. **무넘침(Overflow Zero)**: 모든 `.slide-inner` 및 `.slide-body`에 대해 `scrollHeight <= clientHeight + 1` 및 `scrollWidth <= clientWidth + 1`을 만족한다.
2. **바닥글 무충돌**: 본문 최하단 요소의 `bottom` 좌표가 바닥글(`.posco-footer`, `y = 688px`)과 최소 `6px` 이상 떨어져 겹치지 않는다.
3. **상단 대제목 1줄 유지**: 모든 본문·첨부 슬라이드의 `.posco-header h1`이 1줄(`height <= 42px`)을 넘지 않고 우측 밝은 프리즘 영역까지 침범하지 않는다(`width <= 790px`).
4. **직각 테두리 준수**: `border`가 선언된 모든 박스·패널·카드·표·점선 상자의 계산된 `border-radius`가 `0px`이다.
5. **표 가독성**: 모든 표에서 헤더 행이 명확히 구분되고, 열 너비가 깨져 한 글자씩 세로로 떨어지는 셀이 없으며, 숫자가 우측 정렬되어 있다.
6. **색상 대비**: 흰 배경 위 노랑 등 저대비 텍스트가 없고, 배너 좌측 흰 대제목과 본문 코발트 블루 강조 텍스트가 선명하다.

### 기능·데이터 검증
7. **초안 사실·수치 보존**: 원문의 숫자, 단위, 기간, 조건, 계획/실적 구분이 누락·변형되지 않았고 임의로 만든 수치가 없다.
8. **쪽번호 정합성**: 표지에는 쪽번호가 없고, 본문 슬라이드는 `1/N` ~ `N/N`이 연속 일치하며, 첨부는 일관된 첨부 번호를 가진다.
9. **탐색 동작**: JS 구문 오류가 없고, 표지 목차 클릭·`←`/`→` 이동·`V` 연속보기·`G` 목차 오버레이·본문↔첨부 점프 버튼이 정상 작동한다.
10. **오프라인 단독 실행**: 외부 `<link>`, `<script src="http...">`, 외부 이미지 URL이 전혀 없어 사내 오프라인 환경에서도 완전히 동일하게 렌더링된다.
