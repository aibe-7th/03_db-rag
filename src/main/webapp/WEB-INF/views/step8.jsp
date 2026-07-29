<%-- src/main/webapp/WEB-INF/views/step8.jsp --%>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<html>
<head><meta charset="UTF-8"><title>Step 8 - 메타데이터 필터와 출처</title></head>
<body style="font-family: sans-serif; margin: 40px;">
<h2>Step 8 — 메타데이터 필터와 출처 표시</h2>
<p><a href="<c:url value='/'/>">← 홈</a></p>

<form method="post" action="<c:url value='/step8'/>">
    <textarea name="question" rows="3" cols="70"><c:out value="${question}"/></textarea><br/><br/>
    카테고리
    <select name="category">
        <option value="">전체</option>
        <option value="framework" ${category == 'framework' ? 'selected' : ''}>framework</option>
        <option value="faq" ${category == 'faq' ? 'selected' : ''}>faq</option>
        <option value="guide" ${category == 'guide' ? 'selected' : ''}>guide</option>
        <option value="manual" ${category == 'manual' ? 'selected' : ''}>manual</option>
        <option value="general" ${category == 'general' ? 'selected' : ''}>general</option>
    </select>
    <span>(비우면 전체 문서에서 검색한다)</span><br/><br/>
    <button type="submit">질문</button>
</form>

<c:if test="${not empty error}">
    <p><c:out value="${error}"/></p>
</c:if>

<c:if test="${not empty answer}">
    <h3>답변</h3>
    <pre id="raw" hidden><c:out value="${answer}"/></pre>
    <div id="answer"></div>
</c:if>

<c:if test="${not empty sources}">
    <h3>출처</h3>
    <table border="1" cellpadding="6" cellspacing="0">
        <tr><th>#</th><th>source</th><th>category</th><th>내용 발췌</th></tr>
        <c:forEach var="d" items="${sources}" varStatus="s">
            <tr>
                <td><c:out value="${s.count}"/></td>
                <td><c:out value="${d.metadata['source']}"/></td>
                <td><c:out value="${d.metadata['category']}"/></td>
                <td><c:out value="${fn:substring(d.text, 0, fn:length(d.text) > 80 ? 80 : fn:length(d.text))}"/>...</td>
            </tr>
        </c:forEach>
    </table>
</c:if>
<c:if test="${empty sources and not empty answer}">
    <p>이번 호출에서 컨텍스트로 쓰인 문서가 없다.</p>
</c:if>

<script src="https://cdn.jsdelivr.net/npm/marked@15/marked.min.js"></script>
<script>
    const raw = document.getElementById('raw');
    if (raw) {
        document.getElementById('answer').innerHTML = marked.parse(raw.textContent);
    }
</script>
</body>
</html>
