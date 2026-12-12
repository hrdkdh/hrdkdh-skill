# HTML 뷰어 런타임, 인쇄 규격 및 품질 검수 (Runtime & QA)

포스코 페이퍼 보고서 HTML은 **인터넷·CDN 없이 사내망·로컬 파일(`file://`)·이메일 첨부 환경에서 단독 실행**되어야 하며, 화면 발표(슬라이드 보기), 문서 검토(연속 스크롤 보기), A4 가로 PDF 출력의 3가지 사용 방식을 모두 지원한다.

---

## 1. 단일 파일 HTML 뷰어 기능 요구사항

[assets/template.html](../assets/template.html)에 기본 구현되어 있으며, 보고서 생성 시 아래 기능을 유지한다.

1. **고정 A4 가로 캔버스 스케일링 (`1040 × 720`) 및 모바일 중앙 정렬**:
   - 슬라이드 보기 모드(기본)에서 `.deck`은 플렉스 축소(`flex-shrink`) 영향을 받지 않도록 `position: absolute; top: calc(50% - 21px); left: 50%; transform: translate(-50%, -50%) scale(var(--deck-scale));`으로 배치하고, JS가 `Math.min((vw - padX) / 1040, (vh - padY) / 720)`로 `--deck-scale`을 실시간 계산해 모바일·데스크톱 어떤 해상도에서도 우측 치우침·잘림 없이 정중앙에 스케일링한다.
   - 하단 `.toolbar .tb-counter`에는 `white-space: nowrap; flex-shrink: 0;`과 모바일(`max-width: 520px`) 컴팩트 패딩을 적용해 `9 / 9` 카운터가 세로로 줄바꿈되지 않게 유지한다.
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

## 3. 생성 후 최종 품질 검수 체크리스트 (16항목 QA)

HTML을 완성한 뒤 반드시 아래 16개 항목을 점검한다. 브라우저 렌더링 도구가 있으면 실제 화면 캡처와 PDF 출력까지 직접 눈으로 확인하고, 도구가 없으면 코드 수준 검증과 미검증 범위를 정직하게 알린다.

### 레이아웃·밀도·시각·타이포그래피 검증
1. **적정 채움률(78~90%) · 블럭 간 과다 여백 금지 · 12pt 최소 본문 크기**: 본문이 40% 이상 텅 비거나 `justify-content: space-between` / `margin-top: auto` 남용으로 블럭 사이가 휑하게 벌어지지 않으며, 표 상하 패딩(`8.5~10px`)·줄간격(`1.45~1.50`)이 넉넉하다. **주석을 제외한 일반 문장 폰트는 `12pt(16px)`를 최우선 최소 크기로 적용**하고, 정말 불가피한 경우에만 `11pt(14.7px)` 하한선을 지킨다(`11pt` 미만 일반 문장 0건).
2. **임의 수동 `<br>` 금지**: 컬럼 폭의 75%도 채우지 못한 상태에서 문장 중간에 수동 `<br>`을 넣어 오른쪽 30~40%를 비운 줄이 없다.
3. **오픈 텍스트와 직각 박스의 균형 · 박스 내부 여백 최소화**: 상단 개요·이슈는 오픈 텍스트로 시원하게 풀되, 하단 병렬 대응 방향·실행 과제(2~4열)는 **직각 박스(`.rec-box`, `border-radius: 0`)**로 묶어 하단 무게중심과 균형을 확보한다. 단, **박스 높이를 바닥까지 억지로 늘려 박스 내부 아래에 큰 빈 공간(>16px)이 남지 않도록** 콘텐츠 자연 높이에 맞추고, 남는 여유는 섹션 간 간격으로 배분한다. 본문 장당 표는 0~1개 이내로 절제한다.
4. **의미 없는 가로 구분선 금지**: 섹션 제목(`❑ ...`) 바로 위에 의도가 불명확한 굵은 가로 구분선(`border-top: 2px`)이 떠 있지 않다.
5. **표 선 최소화 & 숫자 우측 정렬**: 모든 표의 **좌측·우측 외곽선이 없고**, 기본 표에 **내부 세로선이 없다**(`.posco-table--vlines` 예외 시에도 좌우 외곽선 없음). 본문 숫자 셀은 오른쪽 맞춤(`.num`, `tabular-nums`)이 적용되어 있다.
6. **차트 밀도 & 左 차트·右 해석**: 값 2개짜리 단출한 막대 차트에 좌측 1/3을 비우지 않고, 단독 차트 구역은 3~5개 지표(눈금선 삭제, 수치 직접 표기, 출처 열 정렬)로 구성한다.
7. **자간 축소 1줄 맞춤 & 헤드 메시지(최대 20pt 1줄) 규칙**: 본문 최상단 헤드 메시지(`.open-headline`)는 넉넉한 상하 여백(`padding: 8px 0 13px`)과 최대 `20pt(26.5px)` 크기로 시원하게 배치하되 **반드시 1줄을 유지**한다(넘치면 ① 자간 축소 우선 → ② 폰트 크기 축소). 일반 불릿·표 셀·권고 박스에서도 끝 1~2어절 낙오를 자간 축소(`.tight`~`.tight-max`, `-0.06em` 한도) 또는 문장 압축으로 1줄 마감한다.
8. **맑은 고딕 기준 무넘침(Overflow Zero) & 바닥글 무충돌**:
   - **OS 무관 맑은 고딕 기준 점검**: Mac/Linux 환경에서는 `fc-list | grep -i malgun`으로 맑은 고딕 설치 여부를 확인하고, 미설치 시에도 반드시 `@font-face`의 `Malgun Gothic Metric Fallback`(`size-adjust: 113%`)이 활성화된 상태에서 렌더링·PDF를 확인한다.
   - 모든 `.slide-inner`, `.slide-body`, `.rec-box`가 `scrollHeight <= clientHeight + 1`, `scrollWidth <= clientWidth + 1`을 만족하며, 최하단 요소와 `.posco-footer` 사이 최소 `8px` 이상 간격(및 Windows 맑은 고딕 줄바꿈 대비 세로 여유 24px+)이 확보된다. 출처는 본문에 중복 배치하지 않고 `.posco-footer`에 통합한다.
9. **상단 배너·표지 풀블리드 · 1줄 대제목 · 연속 타이틀 연한 회색**: `Unlimited-SVG` 공유 `<symbol>`이 화면·PDF 모두에서 여백 띠 없이 꽉 차며, `.posco-header h1`이 1줄을 넘지 않는다. 동일 타이틀이 반복될 때 `(1/2)`, `(2/2)` 표기 없이 첫 장만 흰색(`#FFFFFF`), 후속 장은 연한 회색(`.is-cont`, `#C7D4DF`)으로 처리되어 있다.
10. **직각 테두리·실선/점선 의미 & 한글 줄바꿈**: `border`가 있는 모든 박스의 `border-radius`가 `0px`(그림자·3D 금지)이고, 실선(확정)과 점선(예정·기대효과 구분)이 일관되며 `word-break: keep-all`이 적용되어 있다.
11. **포스코 시각 앵커 & 색상 대비**: 원색 남발 없이 POSCO CI 계열 3색 위계를 지키며, 모든 본문 슬라이드에 **코발트 블루 강조(`.accent`, `#0033CC`)가 3~5곳** 선명하게 적용되어 있다.

### 문안·논리·기능 검증 (Macro / Micro 교정)
12. **수평·수직 논리 & FIR 정합성**: 각 장의 주제(제목)와 결론(헤드라인 1~2줄)이 구분되고, 헤드라인만 이어 읽어도 전체 흐름이 통하며, Fact만 나열된 자료는 첨부로 분리되어 있다.
13. **간결문·동사 다양성·Micro 교정 (`100 - 1 = 0`)**: 두문(`다음과 같이 ~`), 중복어, 모호한 형용사·부사, 논평식 어미(`~할 필요`), 같은 소제목 동사 연속 반복(`확대` 3연발 등), 불필요한 `~할/~수/~있는/~것/~의`, 오탈자·띄어쓰기, 용어 혼용이 없다.
14. **사실·계획·수치 정합성**: 원문의 수치·단위·`%`/`%p`·기간·조건·확실성(`안/예정/검토/전망`)이 보존되고, 표·본문·요약 간 수치가 일치하며 임의로 지어낸 숫자나 실적이 없다.
15. **쪽번호 및 툴바 정합성**: 표지 포함 시 표지는 쪽번호 없음·본문 `1/N`, 표지 생략 단기 보고는 1쪽부터 `1/N`이 연속 일치한다. **1쪽 단독 보고서**에서는 불필요한 `◀ / ▶ / 목차` 버튼을 생략하고, JS 구문 오류 없이 `V` 연속보기·`F` 전체화면·A4 가로 PDF 인쇄(툴바·버튼 숨김)가 정상 작동한다.
16. **오프라인 단독 실행**: SVG 네임스페이스(`http://www.w3.org/2000/svg`) 외 외부 CDN·이미지 및 본문 내 외부 클릭 URL(`https://...`)이 없어 오프라인 사내망에서도 동일하게 열린다.
