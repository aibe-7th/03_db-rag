<%-- src/main/webapp/WEB-INF/views/step5.jsp --%>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<html>
<head><meta charset="UTF-8"><title>Step 5 — 유사도 검색</title></head>
<body style="font-family: sans-serif; margin: 40px;">
<h2>Step 5 — 유사도 검색</h2>
<p><a href="<c:url value='/'/>">← 홈</a></p>

<form method="post" action="<c:url value='/step5'/>">
    질문 <input type="text" name="query" size="50" value="<c:out value='${query}'/>"/><br/><br/>
    topK <input type="number" name="topK" value="${empty topK ? 4 : topK}" min="1" max="20"/>
    임계값 <input type="number" name="threshold" value="${empty threshold ? 0.5 : threshold}" step="0.05" min="0" max="1"/><br/><br/>
    <button type="submit">검색</button>
</form>

<c:if test="${not empty results}">
    <table border="1" cellpadding="6" cellspacing="0">
        <tr><th>#</th><th>유사도</th><th>거리</th><th>내용</th><th>메타데이터</th></tr>
        <c:forEach var="d" items="${results}" varStatus="s">
            <tr>
                <td><c:out value="${s.count}"/></td>
                <td><c:out value="${d.score}"/></td>
                <td><c:out value="${d.metadata['distance']}"/></td>
                <td><c:out value="${d.text}"/></td>
                <td><c:out value="${d.metadata}"/></td>
            </tr>
        </c:forEach>
    </table>
</c:if>
<c:if test="${searched and empty results}">
    <p>임계값을 넘는 결과가 없다. 값을 낮춰 본다.</p>
</c:if>
</body>
</html>
