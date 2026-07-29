package com.example.rag.service;

import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.springframework.ai.document.Document;
import org.springframework.ai.reader.TextReader;
import org.springframework.ai.transformer.splitter.TokenTextSplitter;
import org.springframework.ai.vectorstore.VectorStore;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Service;

import lombok.RequiredArgsConstructor;

/**
 * 파일 원문을 조각(chunk)으로 나누어 벡터 DB에 적재하는 서비스다.
 * 적재 3단계 — Extract(TextReader) → Transform(TokenTextSplitter) → Load(VectorStore.add).
 *
 * VectorStore는 @RequiredArgsConstructor로 생성자 주입하고, Resource는
 * 필드에 @Value로 주입한다. 생성자 주입 대상(final 필드)과 @Value 필드 주입을
 * 같은 클래스에 함께 두어도 스프링이 생성자 호출 이후에 필드 주입을 마저 처리해
 * 주므로 문제없이 컴파일·동작한다 (EXERCISE.md 예시와 동일한 방식).
 */
@Service
@RequiredArgsConstructor
public class IngestService {

    private final VectorStore vectorStore;

    @Value("classpath:docs/sample.txt")
    private Resource sampleDoc;

    /**
     * chunkSize 단위(토큰 수 기준)로 원문을 잘라 벡터 DB에 적재하고, 만들어진 조각 수를 반환한다.
     */
    public int ingest(int chunkSize) {
        // ① Extract — 원문 파일을 통째로 읽어 하나의 Document로 만든다
        List<Document> docs = new TextReader(sampleDoc).get();

        // ② Transform — 청킹. chunkSize가 작을수록 조각 수가 늘어난다
        TokenTextSplitter splitter = TokenTextSplitter.builder()
                .withChunkSize(chunkSize)
                .build();
        List<Document> chunks = splitter.apply(docs);

        // id를 내용 기반 해시로 고정해, 같은 조각을 다시 적재하면 새 행이 아니라
        // 기존 행을 덮어쓰도록 만든다 (중복 적재 방지)
        List<Document> stable = chunks.stream()
                .map(c -> Document.builder()
                        .id(UUID.nameUUIDFromBytes(
                                ("sample.txt:" + c.getText()).getBytes(StandardCharsets.UTF_8)).toString())
                        .text(c.getText())
                        .metadata(Map.of("source", "sample.txt", "category", "guide"))
                        .build())
                .toList();

        // ③ Load — 임베딩 + 저장이 한 번에 이루어진다
        vectorStore.add(stable);
        return stable.size();
    }

    /** source가 sample.txt인 조각을 전부 지운다. 재적재 실험 전에 호출한다. */
    public void clear() {
        vectorStore.delete("source == 'sample.txt'");
    }
}
