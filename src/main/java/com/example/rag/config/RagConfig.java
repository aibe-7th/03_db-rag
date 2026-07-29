package com.example.rag.config;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.chat.client.advisor.vectorstore.QuestionAnswerAdvisor;
import org.springframework.ai.vectorstore.SearchRequest;
import org.springframework.ai.vectorstore.VectorStore;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Step 7~8에서 쓰는 RAG 전용 ChatClient를 만든다.
 * QuestionAnswerAdvisor가 호출 앞뒤로 검색(임베딩 → similaritySearch)과
 * 컨텍스트 조립을 대신 해 주므로, 컨트롤러는 평범한 ChatClient 호출만 하면 된다.
 */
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
