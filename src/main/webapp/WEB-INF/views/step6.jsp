<%-- src/main/webapp/WEB-INF/views/step6.jsp --%>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<html>
<head><meta charset="UTF-8"><title>Step 6 — 문서 적재와 청킹</title></head>
<body style="font-family: sans-serif; margin: 40px;">
<h2>Step 6 — 문서 적재와 청킹</h2>
<p><a href="<c:url value='/'/>">← 홈</a></p>

<c:if test="${not empty message}">
    <p style="color: green;"><c:out value="${message}"/></p>
</c:if>

<p><code>src/main/resources/docs/sample.txt</code> 원문을 chunkSize 단위로 잘라 벡터 DB에 적재한다.</p>

<form method="post" action="<c:url value='/step6'/>">
    chunkSize <input type="number" name="chunkSize" value="400" min="50" max="2000"/><br/><br/>
    <button type="submit">적재</button>
</form>

<form method="post" action="<c:url value='/step6/clear'/>" style="margin-top: 20px;">
    <button type="submit">적재 삭제</button>
</form>

<h3>실행해 보기</h3>
<p>
    먼저 chunkSize=200으로 적재하고 조각 수를 기록한다. Step 5에서 원문 내용을 질문해 결과를 본다.
    그다음 적재 삭제 버튼으로 지우고, chunkSize=1000으로 다시 적재한 뒤 같은 질문을 던져 본다.
    200일 때는 조각이 잘게 쪼개져 문맥이 끊긴 조각이 검색에서 빠지지 않는지,
    1000일 때는 한 조각에 여러 주제가 섞여 질문과 무관한 내용까지 딸려오지 않는지 비교해 본다.
    같은 조각을 두 번 적재해도 id가 내용 기반으로 고정되어 있어 행이 중복되지 않는다는 점도 함께 확인한다.
</p>
</body>
</html>
