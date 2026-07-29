<%-- src/main/webapp/WEB-INF/views/step7.jsp --%>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<html>
<head><meta charset="UTF-8"><title>Step 7 - RAG</title></head>
<body style="font-family: sans-serif; margin: 40px;">
<h2>Step 7 — RAG 답변</h2>
<p><a href="<c:url value='/'/>">← 홈</a></p>

<form method="post" action="<c:url value='/step7'/>">
    <textarea name="question" rows="3" cols="70"><c:out value="${question}"/></textarea><br/>
    <button type="submit">질문</button>
</form>

<c:if test="${not empty answer}">
    <h3>답변</h3>
    <pre id="raw" hidden><c:out value="${answer}"/></pre>
    <div id="answer"></div>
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
