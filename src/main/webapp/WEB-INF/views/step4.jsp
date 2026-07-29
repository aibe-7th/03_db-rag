<%-- src/main/webapp/WEB-INF/views/step4.jsp --%>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<html>
<head><meta charset="UTF-8"><title>Step 4 — Document 저장</title></head>
<body style="font-family: sans-serif; margin: 40px;">
<h2>Step 4 — Document 저장</h2>
<p><a href="<c:url value='/'/>">← 홈</a></p>

<c:if test="${not empty message}">
    <p style="color: green;"><c:out value="${message}"/></p>
</c:if>

<form method="post" action="<c:url value='/step4'/>">
    내용<br/>
    <textarea name="content" rows="4" cols="60"></textarea><br/><br/>
    category <input type="text" name="category" value="general"/><br/><br/>
    <button type="submit">저장</button>
</form>

<h3>실행해 보기 — 붙여 넣을 샘플 문장</h3>
<ul>
    <li>category=framework: Spring AI는 VectorStore로 벡터 DB를 추상화한다.</li>
    <li>category=framework: QuestionAnswerAdvisor는 검색 결과를 프롬프트에 자동으로 덧붙인다.</li>
    <li>category=faq: 환불은 결제일로부터 7일 이내에 가능합니다.</li>
</ul>
<p>저장한 뒤에는 DB에서 <code>vector_store</code> 테이블이 자동 생성된 것을 직접 확인해 본다.</p>
</body>
</html>
