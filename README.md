# rag

PostgreSQL + pgvector 위에 Spring AI로 RAG를 구현하는 실습 프로젝트.

Spring Boot 4 / Java 17 / Spring AI 2.0 / JSP·JSTL / war 패키징.

## Step 목록

| Step | URL | 내용 |
|---|---|---|
| 1 | — | pgvector 확장 활성화 |
| 2 | `/` | 의존성과 DB·모델 연결 설정 |
| 3 | `/step3` | `EmbeddingModel` 로 텍스트를 벡터로 |
| 4 | `/step4` | `VectorStore.add()` 로 `Document` 저장 |
| 5 | `/step5` | `similaritySearch` — `topK` / 유사도 임계값 |
| 6 | `/step6` | `TokenTextSplitter` 로 문서 적재, 청킹 크기 비교 |
| 7 | `/step7` | `QuestionAnswerAdvisor` 로 RAG 완성 |
| 8 | `/step8` | 메타데이터 필터와 출처 표시 |

## 시작하기

1. `cp .env.example .env` 후 `GEMINI_API_KEY`, `GROQ_API_KEY`, `POSTGRES_*` 를 채운다
2. DB에서 `CREATE EXTENSION IF NOT EXISTS vector;` 를 실행한다
3. `RagApplication` 을 실행한다
   - Run Configuration에서 `Add dependencies with "provided" scope to classpath` 를 켜야 한다
4. `http://localhost:8080/` 접속

실습 순서와 예시 코드는 [`EXERCISE.md`](./EXERCISE.md) 에 있다.

---

`.env` 에는 API 키와 DB 비밀번호가 들어가므로 커밋하지 않는다.
