package com.example.rag.service;

import java.util.List;
import java.util.Map;

import org.springframework.ai.document.Document;
import org.springframework.ai.vectorstore.VectorStore;
import org.springframework.stereotype.Service;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class DocumentService {

    private final VectorStore vectorStore;

    public void save(String content, String category) {
        Document doc = new Document(content, Map.of(
                "category", category,
                "source", "manual"));
        // 이 시점에 EmbeddingModel이 내부적으로 호출된다 (add() 안에서 임베딩까지 대신 해 준다)
        vectorStore.add(List.of(doc));
    }
}
