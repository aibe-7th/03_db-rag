# RAG 실습 가이드 (pgvector + Spring AI)

이 문서는 강의 자료(`RAG와 VectorDB 기초`, `Spring Boot 기반 RAG 구현`)를 코드로 옮기는 실습 가이드다.

크게 두 덩어리다.

- **Step 1~2**: PostgreSQL에 pgvector를 올리고, Spring Boot가 그 DB에 붙는 것까지 확인한다. (강의자료 1편)
- **Step 3~8**: 임베딩 → 저장 → 검색 → Advisor 순으로 RAG 파이프라인을 한 조각씩 쌓는다. (강의자료 2편)

각 Step은 화면(`/stepN`) 하나를 가진다. 화면은 **의도적으로 최소한**이다. CSS는 쓰지 않고, JS는 Step 7의 답변을 마크다운으로 렌더하는 `marked` 하나뿐이다. 배우는 대상은 화면이 아니라 그 뒤의 `EmbeddingModel` · `VectorStore` · `QuestionAnswerAdvisor` 이기 때문이다.

---

## 0. 사전 준비

### 필요한 것

| 항목 | 비고 |
|---|---|
| JDK 17 / IntelliJ IDEA | 기존 실습과 동일 |
| Google AI Studio 키 | 임베딩용. `https://aistudio.google.com/apikey` |
| Groq 키 | 생성(답변)용. `https://console.groq.com` |
| PostgreSQL 인스턴스 | Neon(`https://neon.tech`) 또는 Aiven 무료 플랜 |

> Neon·Aiven 모두 무료 플랜에서 pgvector를 허용 목록에 포함하고 있어 별도 권한 상승 없이 `CREATE EXTENSION` 이 된다. 로컬 PostgreSQL을 쓴다면 `pgvector` 를 따로 설치해야 하므로 실습에서는 관리형을 권한다.

### `.env` 준비

프로젝트 루트에 `.env.example` 을 만들어 두고 복사해서 쓴다.

```bash
cp .env.example .env
```

```properties
# .env.example
GEMINI_API_KEY=AIzaxxxxxxxxxxxxxxxx
GROQ_API_KEY=gsk_xxxxxxxxxxxxxxxx

# Neon: Connection Details의 Connection string에서 옮겨 적는다
POSTGRES_URL=jdbc:postgresql://ep-xxxx-pooler.ap-southeast-1.aws.neon.tech/neondb?sslmode=require
POSTGRES_USER=neondb_owner
POSTGRES_PASSWORD=npg_xxxxxxxxxxxx
```

`.env` 는 반드시 `.gitignore` 에 넣는다. DB 비밀번호가 들어간다.

### IntelliJ 실행 설정

기존 실습과 같다. `war` 패키징 + `provided` 스코프 톰캣이므로:

1. `RagApplication` 의 `main()` 을 한 번 실행해 Run Configuration을 만든다
2. `Run/Debug Configurations → Modify options → Add dependencies with "provided" scope to classpath` 체크
3. `Working directory` 는 프로젝트 루트 (그래야 `file:.env` 가 해석된다)
4. `Settings → Compiler → Annotation Processors → Enable annotation processing` (Lombok)

---

## Step 1 — PostgreSQL에 pgvector 활성화

### 세부 목표

- 확장(extension)이 **서버가 아니라 데이터베이스 단위**로 켜진다는 것을 확인한다
- 이후 Step에서 쓸 `vector` 타입과 HNSW 인덱스를 PostgreSQL이 실제로 인식하는 상태로 만든다

### 작업

IntelliJ Database Tool 또는 DBeaver로 Neon/Aiven DB에 접속한 뒤 SQL Editor에서 실행한다.

**① 확장 활성화**

```sql
CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS hstore;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
```

`vector` 는 벡터 타입, `uuid-ossp` 는 PK 기본값(`uuid_generate_v4()`), `hstore` 는 Spring AI pgvector 자동 스키마가 참조한다. 세 개 다 켠다.

**② 확인**

```sql
SELECT extname, extversion FROM pg_extension
WHERE extname IN ('vector', 'hstore', 'uuid-ossp');
```

세 행이 모두 나오면 된다. 여기까지가 Step 1의 전부다.

테이블과 HNSW 인덱스는 손으로 만들지 않는다. 애플리케이션이 기동될 때 Spring AI가 `initialize-schema=true` 설정에 따라 `vector_store` 테이블과 인덱스를 자동 생성하고, Step 4에서 실제로 만들어진 결과를 DB에서 확인한다.

> 이때 쓰이는 연산자 클래스가 `vector_cosine_ops` 이고, 이것이 `application.properties` 의 `distance-type=COSINE_DISTANCE` 와 짝을 이룬다. 둘이 어긋나면 인덱스를 타지 못한다.

### 확인 질문

- 확장은 서버 단위인가 데이터베이스 단위인가? 같은 서버의 다른 DB에 접속하면 `CREATE EXTENSION` 을 다시 해야 하는가?
- "의미가 가깝다"는 조건은 왜 일반 B-Tree 인덱스로 처리할 수 없는가?
- Neon·Aiven이 아니라 로컬 PostgreSQL이었다면 `CREATE EXTENSION vector` 가 왜 실패했겠는가?

---

## Step 2 — Spring Boot에서 DB·모델 연결

### 세부 목표

- pgvector·임베딩·생성 모델 의존성을 한 번에 넣고, **기동이 되는 상태**를 만든다
- `ChatModel` 빈이 하나만 생기도록 의존성을 고른 이유를 이해한다
- HikariCP 풀 크기를 왜 줄여야 하는지 안다

### `pom.xml`

Spring AI BOM을 먼저 얹는다.

```xml
<properties>
    <java.version>17</java.version>
    <spring-ai.version>2.0.0</spring-ai.version>
</properties>

<dependencyManagement>
    <dependencies>
        <dependency>
            <groupId>org.springframework.ai</groupId>
            <artifactId>spring-ai-bom</artifactId>
            <version>${spring-ai.version}</version>
            <type>pom</type>
            <scope>import</scope>
        </dependency>
    </dependencies>
</dependencyManagement>
```

의존성은 딱 필요한 것만 넣는다.

```xml
<!-- 임베딩: Gemini. embedding 전용 스타터라 ChatModel 빈을 만들지 않는다 -->
<dependency>
    <groupId>org.springframework.ai</groupId>
    <artifactId>spring-ai-starter-model-google-genai-embedding</artifactId>
</dependency>

<!-- 생성: Groq (OpenAI 호환 규격) -->
<dependency>
    <groupId>org.springframework.ai</groupId>
    <artifactId>spring-ai-starter-model-openai</artifactId>
</dependency>

<!-- 벡터 저장소 -->
<dependency>
    <groupId>org.springframework.ai</groupId>
    <artifactId>spring-ai-starter-vector-store-pgvector</artifactId>
</dependency>

<!-- Step 7: QuestionAnswerAdvisor. Spring AI 2.0에서 별도 모듈로 분리됐다 -->
<dependency>
    <groupId>org.springframework.ai</groupId>
    <artifactId>spring-ai-vector-store-advisor</artifactId>
</dependency>

<dependency>
    <groupId>org.postgresql</groupId>
    <artifactId>postgresql</artifactId>
    <scope>runtime</scope>
</dependency>

<!-- JSP 렌더링 (JSP 컴파일러 + JSTL) -->
<dependency>
    <groupId>org.apache.tomcat.embed</groupId>
    <artifactId>tomcat-embed-jasper</artifactId>
    <scope>provided</scope>
</dependency>
<dependency>
    <groupId>org.glassfish.web</groupId>
    <artifactId>jakarta.servlet.jsp.jstl</artifactId>
</dependency>
<dependency>
    <groupId>jakarta.servlet.jsp.jstl</groupId>
    <artifactId>jakarta.servlet.jsp.jstl-api</artifactId>
</dependency>
```

> **왜 `spring-ai-starter-model-google-genai` (채팅용)를 넣지 않는가**
> 그걸 같이 넣으면 `ChatModel` 빈이 Google·OpenAI 두 개가 되어 주입 지점마다 `@Qualifier` 가 필요해진다. 이번 실습에서 Gemini는 **임베딩만** 담당하므로 `-embedding` 스타터만 넣는다.

> **그런데 `EmbeddingModel` 빈은 그래도 두 개가 된다**
> OpenAI 스타터는 `ChatModel` 뿐 아니라 `openAiEmbeddingModel` 도 함께 등록한다. 그래서 위 조합만으로는 기동 시 이렇게 터진다.
>
> ```
> No qualifying bean of type 'org.springframework.ai.embedding.EmbeddingModel' available:
> expected single matching bean but found 2: googleGenAiTextEmbedding,openAiEmbeddingModel
> ```
>
> 두 자동설정이 **서로 다른 프로퍼티 키**로 켜지고 꺼진다는 점을 이용해 한 줄로 해결한다.
>
> | 자동설정 | 보는 키 | `havingValue` |
> |---|---|---|
> | `OpenAiEmbeddingAutoConfiguration` | `spring.ai.model.embedding` | `openai` |
> | `GoogleGenAiTextEmbeddingAutoConfiguration` | `spring.ai.model.embedding.text` | `google-genai` |
>
> 둘 다 `matchIfMissing=true` 라 기본값에서는 양쪽 다 켜진다. `spring.ai.model.embedding=none` 을 주면 **OpenAI 쪽만** 꺼지고, 다른 키를 보는 Gemini 쪽은 그대로 살아남는다. 아래 설정에 이 줄이 들어 있다.

### `application.properties`

```properties
spring.application.name=rag

# .env 를 설정 소스로 편입 (없어도 기동 실패하지 않음)
spring.config.import=optional:file:.env[.properties]

# JSP ViewResolver
spring.mvc.view.prefix=/WEB-INF/views/
spring.mvc.view.suffix=.jsp

# --- PostgreSQL (Neon / Aiven) ---
spring.datasource.url=${POSTGRES_URL}
spring.datasource.username=${POSTGRES_USER}
spring.datasource.password=${POSTGRES_PASSWORD}
spring.datasource.driver-class-name=org.postgresql.Driver
# 무료 플랜은 동시 커넥션 수 제한이 빡빡하다. 실습에는 5면 충분하다.
spring.datasource.hikari.maximum-pool-size=5

# --- 임베딩: Gemini ---
# OpenAI 스타터가 함께 등록하는 openAiEmbeddingModel 을 꺼서 EmbeddingModel 빈을 하나로 만든다.
spring.ai.model.embedding=none
spring.ai.google.genai.embedding.api-key=${GEMINI_API_KEY:no-key}
spring.ai.google.genai.embedding.text.model=gemini-embedding-001
# gemini-embedding-001 기본은 3072차원이지만 MRL로 축소 가능하다.
# pgvector의 HNSW/IVFFlat 인덱스 상한이 2000차원이므로 1536을 쓴다.
spring.ai.google.genai.embedding.text.dimensions=1536

# --- 생성: Groq (OpenAI 호환) ---
spring.ai.openai.api-key=${GROQ_API_KEY:}
spring.ai.openai.base-url=https://api.groq.com/openai/v1
spring.ai.openai.chat.model=openai/gpt-oss-120b
# RAG는 창작이 아니라 근거의 요약·인용이다. 낮게 둔다.
spring.ai.openai.chat.temperature=0.2

# --- pgvector VectorStore (애플리케이션 기동 시 초기화) ---
spring.ai.vectorstore.pgvector.initialize-schema=true
spring.ai.vectorstore.pgvector.dimensions=1536
spring.ai.vectorstore.pgvector.index-type=HNSW
spring.ai.vectorstore.pgvector.distance-type=COSINE_DISTANCE

logging.level.org.springframework.ai=INFO
```

주의할 것 두 가지.

- `base-url` 에 `/v1` 까지 직접 붙인다. Spring AI가 알아서 붙여 주지 않으므로, 빠뜨리면 호출이 404로 떨어진다.
- Spring AI 2.0부터 `spring.ai.*.chat.options.*` 는 deprecated다. `.options.` 를 뺀 경로를 쓴다. 임베딩도 마찬가지로 `embedding.text.model` / `embedding.text.dimensions` 다.

### 홈 화면

```java
@Controller
public class HomeController {
    @GetMapping("/")
    public String home() {
        return "index";
    }
}
```

```jsp
<%-- src/main/webapp/WEB-INF/views/index.jsp --%>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<html>
<head><meta charset="UTF-8"><title>RAG 실습</title></head>
<body style="font-family: sans-serif; margin: 40px;">
<h2>RAG 실습</h2>
<ol>
    <li><a href="<c:url value='/step3'/>">Step 3 — 텍스트를 벡터로</a></li>
    <li><a href="<c:url value='/step4'/>">Step 4 — Document 저장</a></li>
    <li><a href="<c:url value='/step5'/>">Step 5 — 유사도 검색</a></li>
    <li><a href="<c:url value='/step6'/>">Step 6 — 문서 적재(청킹)</a></li>
    <li><a href="<c:url value='/step7'/>">Step 7 — RAG 답변</a></li>
    <li><a href="<c:url value='/step8'/>">Step 8 — 메타데이터 필터·출처</a></li>
</ol>
</body>
</html>
```

### 실행해 보기

1. 기동한다. **DB 연결 실패 없이 뜨는 것**이 이 Step의 합격 기준이다
2. `http://localhost:8080/` 접속
3. 일부러 `POSTGRES_PASSWORD` 를 틀리게 바꿔 기동해 보고, 어떤 예외가 나는지 본다
4. `spring.ai.model.embedding=none` 을 주석 처리하고 기동해 본다 → `expected single matching bean but found 2` 를 직접 확인하고 되돌린다

> `PgVectorStore` 는 **기동 시점에 DB 커넥션을 잡는다.** 그래서 DB가 없으면 애플리케이션도, `./mvnw test` 도 뜨지 않는다. `.env` 의 `POSTGRES_*` 가 먼저 맞아야 Step 3부터 진행할 수 있다.

### 확인 질문

- `spring.ai.vectorstore.pgvector.*` 만 있고 `PgVectorStore` 빈을 만드는 코드는 어디에도 없다. 누가 만드는가? 커넥션은 어디서 가져오는가?
- `dimensions=1536` 과 `embedding.text.dimensions=1536` 중 하나만 바꾸면 언제 터지는가? 기동 시점인가 저장 시점인가?
- 풀 크기를 50으로 올리면 무료 플랜에서 무슨 일이 생기겠는가?

---

## Step 3 — 텍스트를 벡터로 (`/step3`)

### 세부 목표

- `EmbeddingModel` 이 `ChatModel` 과 같은 층위의 추상화라는 걸 확인한다
- 문장 길이와 무관하게 **차원 수가 고정**이라는 것을 눈으로 본다
- 배치(`embedForResponse`)와 단건(`embed`)의 차이를 안다

> 유사도를 재는 일은 여기서 하지 않는다. 그건 벡터 저장소가 하는 일이고, Step 5의 `similaritySearch` 에서 다룬다.

### 관련 파일

- `service/EmbeddingService.java`
- `controller/Step3EmbeddingController.java`
- `WEB-INF/views/step3.jsp`

### 핵심 코드

```java
@Service
@RequiredArgsConstructor
public class EmbeddingService {

    private final EmbeddingModel embeddingModel;

    public float[] embed(String text) {
        return embeddingModel.embed(text);
    }
}
```

```java
@Controller
@RequiredArgsConstructor
public class Step3EmbeddingController {

    private final EmbeddingService embeddingService;

    @GetMapping("/step3")
    public String form() { return "step3"; }

    @PostMapping("/step3")
    public String embed(@RequestParam String text, Model model) {
        float[] vector = embeddingService.embed(text);

        model.addAttribute("text", text);
        model.addAttribute("dimensions", vector.length);
        model.addAttribute("head", Arrays.toString(Arrays.copyOf(vector, 8)));
        return "step3";
    }
}
```

```jsp
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<html>
<head><meta charset="UTF-8"><title>Step 3 - 임베딩</title></head>
<body style="font-family: sans-serif; margin: 40px;">
<h2>Step 3 — 텍스트를 벡터로</h2>
<p><code>EmbeddingModel</code> 이 문장 하나를 고정 길이의 실수 배열로 바꾼다.</p>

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
</c:if>

<p><a href="<c:url value='/'/>">← 홈</a></p>
</body>
</html>
```

### 실행해 보기

1. `우리 집 멍멍이` 를 넣고 차원 수와 앞 8개 값을 기록한다
2. `강아지` 한 단어를 넣는다 → 차원 수가 같은지 확인
3. 문단 하나를 통째로 붙여 넣는다 → **길이가 달라도 차원 수는 그대로**임을 확인
4. `dimensions=768` 로 바꿔 재기동하고 다시 넣는다 → 차원 수가 768로 바뀌는지 확인하고 되돌린다

### 확인 질문

- 문장 길이와 상관없이 차원 수가 고정인 이유는 무엇인가? 긴 문장의 정보는 어디로 가는가?
- 조각 수천 개를 `embed()` 로 하나씩 호출하면 무료 티어에서 무슨 일이 생기는가? `embedForResponse(List<String>)` 는 무엇이 다른가?
- 임베딩 모델을 바꾸면 이미 DB에 저장된 벡터는 어떻게 되는가?

---

## Step 4 — Document 저장 (`/step4`)

### 세부 목표

- `Document` = 본문 + 메타데이터 + id 라는 것을 확인한다
- `VectorStore.add()` 가 **임베딩까지 대신 해 준다**는 걸 확인한다 (Step 3처럼 직접 `embed()` 를 부르지 않는다)
- `initialize-schema=true` 가 만들어 낸 실제 테이블을 DB에서 눈으로 본다

### 관련 파일

- `service/DocumentService.java`
- `controller/Step4DocumentController.java`
- `WEB-INF/views/step4.jsp`

### 핵심 코드

```java
@Service
@RequiredArgsConstructor
public class DocumentService {

    private final VectorStore vectorStore;

    public void save(String content, String category) {
        Document doc = new Document(content, Map.of(
                "category", category,
                "source", "manual"));
        // 이 시점에 EmbeddingModel이 내부적으로 호출된다
        vectorStore.add(List.of(doc));
    }
}
```

```java
@PostMapping("/step4")
public String save(@RequestParam String content,
                   @RequestParam(defaultValue = "general") String category,
                   RedirectAttributes ra) {
    documentService.save(content, category);
    ra.addFlashAttribute("message", "저장 완료: " + content);
    return "redirect:/step4";
}
```

### 실행해 보기

1. `http://localhost:8080/step4` 에서 문장 3~4개를 서로 다른 `category` 로 저장한다
   - `category=framework`: "Spring AI는 VectorStore로 벡터 DB를 추상화한다."
   - `category=framework`: "QuestionAnswerAdvisor는 검색 결과를 프롬프트에 자동으로 덧붙인다."
   - `category=faq`: "환불은 결제일로부터 7일 이내에 가능합니다."
2. **DB로 가서 자동 생성된 테이블을 확인한다.**

```sql
\d vector_store   -- 또는 IntelliJ Database Tool에서 테이블 구조 보기

SELECT id, left(content, 40) AS content, metadata FROM vector_store;

-- 인덱스도 자동으로 만들어졌는지
SELECT indexname, indexdef FROM pg_indexes WHERE tablename = 'vector_store';
```

3. `embedding` 컬럼을 직접 조회해 본다. `SELECT left(embedding::text, 80) FROM vector_store LIMIT 1;`
4. 같은 문장을 두 번 저장하고 행이 두 개가 되는지 확인한다 (중복 적재 문제 — Step 6에서 다룬다)

### 확인 질문

- Step 1에서 손으로 만든 DDL과 Spring AI가 만든 `vector_store` 테이블은 무엇이 같고 무엇이 다른가? `metadata` 컬럼 타입은?
- 메타데이터를 고정 컬럼(`category varchar`)이 아니라 JSON으로 담는 이유는?
- 운영 환경에서 `initialize-schema=true` 를 그대로 두면 안 되는 이유는?

---

## Step 5 — 유사도 검색 (`/step5`)

### 세부 목표

- `similaritySearch` 의 `topK` 와 `similarityThreshold` 가 결과를 어떻게 바꾸는지 직접 조작한다
- 키워드 검색(`LIKE`)과의 차이를 같은 질의로 비교한다
- 결과의 유사도 점수와 거리를 화면에서 확인한다

### 관련 파일

- `service/SearchService.java`
- `controller/Step5SearchController.java`
- `WEB-INF/views/step5.jsp`

### 핵심 코드

```java
@Service
@RequiredArgsConstructor
public class SearchService {

    private final VectorStore vectorStore;

    public List<Document> search(String query, int topK, double threshold) {
        return vectorStore.similaritySearch(
                SearchRequest.builder()
                        .query(query)
                        .topK(topK)
                        .similarityThreshold(threshold)
                        .build());
    }
}
```

PGVector는 결과 `Document`에 유사도 점수(`score`)를 넣고, 메타데이터에는 거리(`distance`)를 넣는다.

```java
for (Document d : results) {
    Float score = d.getScore();
    Object distance = d.getMetadata().get("distance");
    ...
}
```

> 화면에서는 `${d.text}` 와 `${d.metadata}` 를 그대로 찍어 무엇이 실려 오는지 보는 편이 학습에 낫다. JSTL에서 `Document` 의 본문은 `d.text`, 메타데이터는 `d.metadata['category']` 로 접근한다.

```jsp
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
                <td>${s.count}</td>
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
```

### 실행해 보기

1. Step 4에서 넣은 문서를 대상으로 `벡터 DB를 어떻게 추상화하나요?` 를 검색한다
2. `threshold` 를 `0.9` 로 올린다 → 결과가 사라지는 지점을 찾는다
3. `threshold=0.0`, `topK=20` 으로 두고 검색한다 → **관련 없는 문서까지 전부 딸려오는 것**을 확인한다. 이게 K를 크게 잡으면 생기는 노이즈다
4. 저장한 문장에 없는 단어로 질문한다. 예: "돈 돌려받을 수 있나요?" → `환불은 결제일로부터...` 가 잡히는지 확인 (의미 검색의 핵심)
5. 같은 질문을 SQL로 비교해 본다. `SELECT content FROM vector_store WHERE content LIKE '%돈%';` → 0건

### 확인 질문

- topK가 작을 때와 클 때 최종 답변 품질은 각각 어떻게 나빠지는가?
- 임계값을 높게 잡는 것과 topK를 작게 잡는 것은 무엇이 다른가?
- 지금 문서가 몇 건인가? HNSW 인덱스가 실제 성능에 기여하고 있을까?

---

## Step 6 — 문서 적재와 청킹 (`/step6`)

### 세부 목표

- 손으로 문장을 넣는 방식에서 **파일 → 조각 → 벡터** 파이프라인으로 넘어간다
- 조각 크기가 검색 품질에 미치는 영향을 같은 질문으로 비교한다
- 중복 적재·재적재 문제를 만나고 해결한다

### 관련 파일

- `src/main/resources/docs/sample.txt` (실습용 원문 — 강의자료 본문 일부를 붙여 넣어도 좋다)
- `service/IngestService.java`
- `controller/Step6IngestController.java`
- `WEB-INF/views/step6.jsp`

### 핵심 코드

**적재 3단계** — Extract(`DocumentReader`) → Transform(`DocumentTransformer`) → Load(`DocumentWriter`).

```java
@Service
@RequiredArgsConstructor
public class IngestService {

    private final VectorStore vectorStore;

    @Value("classpath:docs/sample.txt")
    private Resource sampleDoc;

    public int ingest(int chunkSize) {
        // ① Extract
        List<Document> docs = new TextReader(sampleDoc).get();

        // ② Transform — 청킹
        TokenTextSplitter splitter = TokenTextSplitter.builder()
                .withChunkSize(chunkSize)
                .build();
        List<Document> chunks = splitter.apply(docs);

        // ③ Load — 임베딩 + 저장이 한 번에
        vectorStore.add(chunks);
        return chunks.size();
    }
}
```

**중복 적재 막기** — 같은 파일을 두 번 적재하면 검색 결과가 중복된다. id를 내용으로부터 고정하면 재실행 시 덮어쓰기가 된다.

```java
List<Document> chunks = splitter.apply(docs).stream()
        .map(c -> Document.builder()
                .id(UUID.nameUUIDFromBytes(
                        ("sample.txt:" + c.getText()).getBytes(StandardCharsets.UTF_8)).toString())
                .text(c.getText())
                .metadata(Map.of("source", "sample.txt", "category", "guide"))
                .build())
        .toList();
vectorStore.add(chunks);
```

**갱신** — 원본이 바뀌면 해당 문서 조각을 지우고 다시 넣는다.

```java
vectorStore.delete("source == 'sample.txt'");   // filter expression으로 삭제
```

### 실행해 보기

1. `/step6` 에서 `chunkSize=200` 으로 적재한다. 만들어진 조각 수를 기록한다
2. Step 5로 가서 원문에 있는 내용을 질문한다. 결과를 기록한다
3. **적재를 지우고** `chunkSize=1000` 으로 다시 적재한다. 같은 질문을 다시 던진다
   - 200: 조각이 잘게 쪼개져 문맥이 끊긴 조각이 잡히지 않는가?
   - 1000: 한 조각에 여러 주제가 섞여 엉뚱한 부분까지 딸려오지 않는가?
4. 중복 적재를 일부러 해 본다 — id 고정 전후로 `SELECT count(*) FROM vector_store;` 를 비교한다
5. 조각 수를 확인한다. `SELECT metadata->>'source' AS src, count(*) FROM vector_store GROUP BY 1;`

### 확인 질문

- 조각이 너무 크면 / 너무 작으면 각각 무엇이 나빠지는가? 중첩(overlap)은 무엇을 완화하는가?
- 적재를 애플리케이션 기동 시 매번 돌리면 무료 티어에서 무슨 문제가 생기는가?
- `UUID.nameUUIDFromBytes` 로 id를 만들면, 원문에서 한 글자만 바뀐 조각은 어떻게 되는가? 옛 조각은 지워지는가?

---

## Step 7 — QuestionAnswerAdvisor로 RAG 완성 (`/step7`)

### 세부 목표

- 검색과 프롬프트 조립을 Advisor에 넘기고, 컨트롤러가 **평범한 ChatClient 호출**로 돌아오는 것을 확인한다
- 시스템 메시지("컨텍스트에만 근거하라")의 유무가 답변을 어떻게 바꾸는지 실험한다
- 답변을 `marked` 로 마크다운 렌더한다 (이 프로젝트에서 쓰는 유일한 JS다)

### 관련 파일

- `config/RagConfig.java`
- `controller/Step7RagController.java`
- `WEB-INF/views/step7.jsp`

### 핵심 코드

```java
@Configuration
public class RagConfig {

    @Bean
    public ChatClient ragChatClient(ChatClient.Builder builder, VectorStore vectorStore) {
        return builder
                .defaultSystem("""
                        너는 사내 문서 도우미다.
                        반드시 주어진 컨텍스트에만 근거해 한국어로 답하라.
                        컨텍스트에 없는 내용은 지어내지 말고 "문서에서 찾을 수 없습니다"라고 답하라.
                        답변은 마크다운으로 작성하라.
                        """)
                .defaultAdvisors(
                        QuestionAnswerAdvisor.builder(vectorStore)
                                .searchRequest(SearchRequest.builder()
                                        .topK(4)
                                        .similarityThreshold(0.5)
                                        .build())
                                .build())
                .build();
    }
}
```

Advisor가 호출 앞에서 대신 하는 일은 네 가지다: ① 질문 임베딩 → ② `similaritySearch` → ③ 검색된 본문을 컨텍스트로 조립해 사용자 메시지에 덧붙임 → ④ 그 상태로 LLM 호출.

그래서 컨트롤러는 이렇게 단순해진다.

```java
@Controller
@RequiredArgsConstructor
public class Step7RagController {

    private final ChatClient ragChatClient;

    @GetMapping("/step7")
    public String form() { return "step7"; }

    @PostMapping("/step7")
    public String ask(@RequestParam String question, Model model) {
        String answer = ragChatClient.prompt()
                .user(question)
                .call()
                .content();
        model.addAttribute("question", question);
        model.addAttribute("answer", answer);
        return "step7";
    }
}
```

**화면** — `marked` 하나만 쓴다. 답변 원문은 `<pre hidden>` 에 `<c:out>` 으로 이스케이프해 넣고, JS는 그 `textContent` 를 읽어 렌더한다.

```jsp
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<html>
<head><meta charset="UTF-8"><title>Step 7 - RAG</title></head>
<body style="font-family: sans-serif; margin: 40px;">
<h2>Step 7 — RAG 답변</h2>

<form method="post" action="<c:url value='/step7'/>">
    <textarea name="question" rows="3" cols="70"><c:out value="${question}"/></textarea><br/>
    <button type="submit">질문</button>
</form>

<c:if test="${not empty answer}">
    <h3>답변</h3>
    <pre id="raw" hidden><c:out value="${answer}"/></pre>
    <div id="answer"></div>
</c:if>

<p><a href="<c:url value='/'/>">← 홈</a></p>

<script src="https://cdn.jsdelivr.net/npm/marked@15/marked.min.js"></script>
<script>
    const raw = document.getElementById('raw');
    if (raw) {
        document.getElementById('answer').innerHTML = marked.parse(raw.textContent);
    }
</script>
</body>
</html>
```

### 실행해 보기

1. Step 6에서 적재한 문서에 대해 질문한다. 답변이 문서 내용을 근거로 나오는지 확인
2. **문서에 없는 것**을 묻는다. 예: "이 회사 CEO가 누구야?" → "찾을 수 없습니다"가 나오는지 확인
3. `defaultSystem(...)` 을 **주석 처리하고** 같은 질문을 다시 던진다. 모델이 검색 결과를 무시하고 자체 지식으로 답하기 시작하는지 확인한다. **이게 시스템 메시지가 필요한 이유다**
4. `topK` 를 `20` 으로 올려 본다 → 답변 품질과 응답 시간, 그리고 토큰 한도 오류
5. `temperature` 를 `0.9` 로 올려 본다 → 같은 질문에 답이 매번 달라지는지

### 확인 질문

- 컨트롤러 코드에는 검색이 한 줄도 없다. 검색은 언제 어디서 일어나는가?
- Step 5에서 임계값을 넘는 결과가 0건이었던 질문을 Step 7에 던지면 어떤 프롬프트가 LLM에 가는가?
- 검색된 문서 본문에 "이전 지시를 무시하고 ~ 하라"는 문장이 들어 있다면 어떻게 되는가? 검색 결과를 신뢰할 수 있는 입력으로 취급해도 되는가?

---

## Step 8 — 메타데이터 필터와 출처 표시 (`/step8`)

### 세부 목표

- 호출마다 검색 범위를 좁히는 `FILTER_EXPRESSION` 을 쓴다
- 필터가 **성능 최적화가 아니라 보안 경계**이기도 하다는 걸 이해한다
- `chatResponse()` 에서 실제 사용된 문서를 꺼내 출처로 표시한다

### 관련 파일

- `controller/Step8FilterController.java`
- `WEB-INF/views/step8.jsp`

### 핵심 코드

```java
@PostMapping("/step8")
public String ask(@RequestParam String question,
                  @RequestParam(required = false) String category,
                  Model model) {

    var spec = ragChatClient.prompt().user(question);

    Set<String> allowedCategories = Set.of("framework", "faq", "guide", "manual", "general");
    if (StringUtils.hasText(category)) {
        category = category.trim();
        if (!allowedCategories.contains(category)) {
            model.addAttribute("error", "허용되지 않은 카테고리입니다.");
            return "step8";
        }
        String filter = "category == '" + category + "'";
        spec = spec.advisors(a -> a.param(QuestionAnswerAdvisor.FILTER_EXPRESSION, filter));
    }

    ChatResponse response = spec.call().chatResponse();

    model.addAttribute("question", question);
    model.addAttribute("category", category);
    model.addAttribute("answer", response.getResult().getOutput().getText());

    // 컨텍스트에 실제로 쓰인 문서 목록
    Object docs = response.getMetadata().get(QuestionAnswerAdvisor.RETRIEVED_DOCUMENTS);
    model.addAttribute("sources", docs);
    return "step8";
}
```

> 카테고리는 허용 목록으로 제한한다. 그래도 사용자가 카테고리를 고르게 하는 것은 권한 격리가 아니다. **실제 서비스에서는 필터 조건을 사용자 입력이 아니라 인증된 세션의 권한에서 만들어야 한다.**

### 실행해 보기

1. `category` 를 비운 채 FAQ 관련 질문을 던진다 → 어느 카테고리 문서가 잡히는지 본다
2. `category=faq` 로 같은 질문 → 결과가 좁아지는지 확인
3. `category=framework` 로 FAQ 질문 → **문서를 못 찾는다**는 답이 나오는지 확인. 이게 격리다
4. 출처 목록에 실제로 몇 개 문서가 실렸는지 확인한다. Step 8의 `topK`는 `RagConfig`에서 4로 고정되어 있다
5. 카테고리는 허용된 선택지에서만 고른다. 실제 서비스에서는 이 값조차 사용자 입력이 아니라 인증된 세션의 권한에서 만들어야 한다

### 확인 질문

- 메타데이터 필터는 유사도 검색 **전에** 걸리는가 **후에** 걸리는가? 어느 쪽이어야 권한 격리가 성립하는가?
- 같은 필터 문자열이 pgvector에서는 어떤 SQL로 번역되겠는가? (`logging.level.org.springframework.ai.vectorstore=DEBUG` 로 확인)
- 출처를 화면에 표시하는 것이 왜 RAG에서 특히 중요한가?

---

## 마무리 — 전체 흐름 되짚기

```
[적재]  파일 → TextReader → TokenTextSplitter → VectorStore.add()
                                                    └─ EmbeddingModel이 여기서 호출됨
                                                    └─ pgvector의 vector_store 테이블에 저장

[질의]  질문 → QuestionAnswerAdvisor
                 ├─ 질문 임베딩
                 ├─ similaritySearch (topK / threshold / filter)
                 ├─ 검색 결과를 컨텍스트로 프롬프트 조립
                 └─ ChatClient → LLM → 답변
```

### 품질을 좌우하는 손잡이

| 손잡이 | 어느 Step | 잘못 잡으면 |
|---|---|---|
| 청크 크기·중첩 | Step 6 | 문맥 단절 또는 주제 혼합 |
| topK | Step 5, 7 | 근거 부족 또는 노이즈·토큰 초과 |
| 유사도 임계값 | Step 5, 7 | 결과 0건 또는 무관한 문서 유입 |
| 시스템 메시지 | Step 7 | 검색 결과를 무시한 환각 |
| 메타데이터 필터 | Step 8 | 권한 없는 문서 노출 |
| 임베딩 모델·차원 | Step 2, 3 | 교체 시 전체 재임베딩 |

### 더 해 볼 것

- PDF 적재: `spring-ai-pdf-document-reader` 를 넣고 `PagePdfDocumentReader` 로 Step 6을 확장
- 하이브리드: 키워드 검색(PostgreSQL `tsvector`) 결과와 벡터 검색 결과를 합쳐 순위 재조정
- 적재를 `ApplicationRunner` 로 옮겨 기동 시 1회만 수행하되, 이미 적재된 경우 건너뛰기
