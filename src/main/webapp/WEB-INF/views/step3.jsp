<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<html>
<head><meta charset="UTF-8"><title>Step 3 - 임베딩</title></head>
<body style="font-family: sans-serif; margin: 40px;">
<h2>Step 3 — 텍스트를 벡터로</h2>
<p>
    <code>EmbeddingModel</code> 이 문장 하나를 고정 길이의 실수 배열로 바꾼다.
    문장 길이와 상관없이 차원 수가 항상 같다는 점을 확인한다.
</p>

<form method="post" action="<c:url value='/step3'/>">
    <input type="text" name="text" size="60" value="<c:out value='${text}'/>" placeholder="우리 집 멍멍이"/><br/><br/>
    <button type="submit">임베딩</button>
</form>

<c:if test="${not empty dimensions}">
    <h3>결과</h3>
    <table border="1" cellpadding="6" cellspacing="0">
        <tr><th>입력</th><td><c:out value="${text}"/></td></tr>
        <tr><th>차원 수</th><td><c:out value="${dimensions}"/></td></tr>
        <tr><th>앞 8개 값</th><td><c:out value="${head}"/></td></tr>
    </table>
    <p>
        긴 문장과 짧은 문장을 번갈아 넣어 봐도 차원 수는 그대로다.
        이 숫자 배열이 Step 4에서 <code>vector_store</code> 테이블의 <code>embedding</code> 컬럼에 저장된다.
    </p>
</c:if>

<p><a href="<c:url value='/'/>">← 홈</a></p>
</body>
</html>
