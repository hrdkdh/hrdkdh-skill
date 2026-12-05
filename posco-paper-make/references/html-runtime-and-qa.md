# HTML 뷰어 런타임, 인쇄 규격 및 품질 검수 (Runtime & QA)

포스코 페이퍼 보고서 HTML은 **인터넷·CDN 없이 사내망·로컬 파일(`file://`)·이메일 첨부 환경에서 단독 실행**되어야 하며, 화면 발표(슬라이드 보기), 문서 검토(연속 스크롤 보기), A4 가로 PDF 출력의 3가지 사용 방식을 모두 지원한다.

---

## 1. 단일 파일 HTML 뷰어 기능 요구사항

[assets/template.html](../assets/template.html)에 기본 구현되어 있으며, 보고서 생성 시 아래 기능을 유지한다.

1. **고정 A4 가로 캔버스 스케일링 (`1040 × 720`)**:
   - 슬라이드 보기 모드(기본)에서는 `.stage`가 뷰포트 중앙에 배치되고, JS가 `Math.min((vw - padX) / 1040, (vh - padY) / 720)`로 `--deck-scale`을 실시간 계산해 어떤 해상도에서도 레이아웃이 깨지지 않게 비율 유지 스케일링한다.
2. **슬라이드 보기 ↔ 연속 보기(Paper Mode) 전환**:
   - `V` 키 또는 하단 툴바의 `연속보기` 버튼으로 `body.mode-paper` 전환을 지원한다.
3. **키보드·마우스·터치 탐색**:
   - `ArrowRight` / `PageDown` / `Space`: 다음 슬라이드
   - `ArrowLeft` / `PageUp`: 이전 슬라이드
   - `Home` / `End`: 첫 슬라이드 / 마지막 슬라이드
   - `F` 전체화면, `G` 목차 오버레이, `V` 연속보기 전환, `Escape` 닫기
   - 모바일 가로 스와이프(`45px` 임계치) 및 해시 URL(`#slide-N`) 지원
4. **표지 목차 및 본문↔첨부 상호 이동**:
   - 표지 목차 클릭 이동(`data-goto`) 및 본문↔첨부 점프(`.jump-btn`, `.return-btn`) 지원.
5. **공유 SVG 심볼 안전 배치**:
   - 표지·헤더 배경의 `<defs>`와 `<symbol>`은 반드시 `<body>` 최상단(모든 `.slide` 바깥)에 두어 `display: none` 비활성 슬라이드 전환 및 PDF 인쇄에서도 그라데이션이 깨지지 않게 한다. 각 슬라이드에서는 `viewBox="0 0 ..."`과 `<use width height>`로 참조한다.

---

## 2. A4 가로 인쇄 / PDF 저장 규격 (`@media print`)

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

---

## 3. 생성 후 최종 품질 검수 체크리스트 (12항목 QA)

HTML을 완성한 뒤 반드시 아래 12개 항목을 점검한다. 브라우저 렌더링 도구가 있으면 실제 화면 캡처와 PDF 출력까지 직접 눈으로 확인하고, 도구가 없으면 코드 수준 검증과 미검증 범위를 정직하게 알린다.

### 레이아웃·시각 절제 검증
1. **오픈 텍스트 우선 & 표·박스 절제**: 본문 슬라이드당 표가 0~1개 이내이며, 단순 개요·목적·일정 흐름·체크리스트 등이 불필요한 박스나 표에 갇히지 않고 충분한 여백을 유지한다.
2. **표 선 최소화 준수**: 모든 표의 **좌측·우측 외곽선이 없고**, 기본 표에 **내부 세로선이 없다**. (초고밀도 다열표의 예외 `.posco-table--vlines`만 옅은 세로선 허용, 좌우 외곽선은 여전히 없음.)
3. **무넘침(Overflow Zero)**: 모든 `.slide-inner` 및 `.slide-body`가 `scrollHeight <= clientHeight + 1`, `scrollWidth <= clientWidth + 1`을 만족한다.
4. **바닥글 무충돌**: 본문 최하단 요소와 바닥글(`.posco-footer`) 사이 최소 `8px` 이상 간격이 확보되어 겹치지 않는다.
5. **상단 배너·표지 풀블리드 및 1줄 대제목**: `Unlimited-SVG` 공유 `<symbol>`이 화면·PDF 모두에서 여백 띠 없이 꽉 차며, `.posco-header h1`이 1줄을 넘지 않는다.
6. **직각 테두리 & 한글 줄바꿈**: `border`가 있는 모든 박스의 `border-radius`가 `0px`이고, `word-break: keep-all`이 적용되어 어절 중간이 어색하게 끊기지 않는다.
7. **색상 대비**: 흰 배경 위 저대비 텍스트가 없고, 배너 좌측 흰 대제목과 본문 코발트 블루 강조(`#0033CC`)가 선명하다.

### 문안·논리·기능 검증
8. **스토리라인·결론 명확성**: 각 페이지의 제목(주제)과 리드/헤드라인(결론)이 구분되고, 헤드라인만 이어 읽어도 전체 논리가 통한다.
9. **사실·계획·수치 정합성**: 원문의 수치·단위·`%`/`%p`·기간·조건·확실성(`안/예정/검토`)이 보존되고, 임의로 지어낸 숫자나 실적이 없다.
10. **쪽번호 정합성**: 표지 포함 시 표지는 쪽번호 없음·본문 `1/N`, 표지 생략 단기 보고는 1쪽부터 `1/N`이 연속 일치한다.
11. **탐색·인쇄 동작**: JS 구문 오류가 없고, `←`/`→`, `V` 연속보기, `G` 목차, 목차/첨부 점프, A4 가로 PDF 인쇄가 정상 작동한다.
12. **오프라인 단독 실행**: SVG 네임스페이스(`http://www.w3.org/2000/svg`) 외 외부 URL이 전혀 없어 오프라인 사내망에서도 동일하게 열린다.
