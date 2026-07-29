<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<html>
<head>
    <meta charset="UTF-8">
    <title>RAG 실습</title>
</head>
<body style="font-family: sans-serif; margin: 40px;">
<h2>RAG 실습 — pgvector + Spring AI</h2>
<p>
    Step 1(pgvector 확장 활성화)과 Step 2(연결 설정)는 화면이 없다.
    이 페이지가 보인다면 Step 2까지 끝난 것이다. 자세한 순서는 <code>EXERCISE.md</code> 를 본다.
</p>

<h3>실습 화면</h3>
<ol>
    <li>
        <a href="<c:url value='/step3'/>">Step 3 — 텍스트를 벡터로</a>
        <br/>문장 하나를 임베딩해 벡터의 차원과 일부 값을 확인한다.
    </li>
    <li>
        <a href="<c:url value='/step4'/>">Step 4 — Document 저장</a>
        <br/><code>VectorStore.add()</code> 로 문서를 넣고 DB에 생긴 테이블을 확인한다.
    </li>
    <li>
        <a href="<c:url value='/step5'/>">Step 5 — 유사도 검색</a>
        <br/><code>topK</code> 와 유사도 임계값을 바꿔 가며 검색 결과를 관찰한다.
    </li>
    <li>
        <a href="<c:url value='/step6'/>">Step 6 — 문서 적재와 청킹</a>
        <br/>파일을 조각내어 적재한다. 조각 크기를 바꿔 검색 품질을 비교한다.
    </li>
    <li>
        <a href="<c:url value='/step7'/>">Step 7 — RAG 답변</a>
        <br/><code>QuestionAnswerAdvisor</code> 가 검색과 프롬프트 조립을 대신한다.
    </li>
    <li>
        <a href="<c:url value='/step8'/>">Step 8 — 메타데이터 필터와 출처</a>
        <br/>검색 범위를 좁히고, 답변의 근거가 된 문서를 표시한다.
    </li>
</ol>

<p style="border-left:4px solid #f0ad4e; padding-left:12px;">
    Step 3부터는 외부 API를 호출한다. <code>.env</code> 에 <code>GEMINI_API_KEY</code>,
    <code>GROQ_API_KEY</code>, <code>POSTGRES_*</code> 가 채워져 있어야 한다.
</p>
</body>
</html>
