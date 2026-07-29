package com.example.rag.controller;

import java.util.List;
import java.util.Set;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.chat.client.advisor.vectorstore.QuestionAnswerAdvisor;
import org.springframework.ai.chat.model.ChatResponse;
import org.springframework.ai.document.Document;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.util.StringUtils;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;

import lombok.RequiredArgsConstructor;

/**
 * 메타데이터 필터로 검색 범위를 좁히고, 실제로 컨텍스트에 쓰인 문서를
 * 출처로 화면에 보여 준다.
 */
@Controller
@RequiredArgsConstructor
public class Step8FilterController {

    private static final Set<String> ALLOWED_CATEGORIES = Set.of(
            "framework", "faq", "guide", "manual", "general");

    private final ChatClient ragChatClient;

    @GetMapping("/step8")
    public String form() {
        return "step8";
    }

    @PostMapping("/step8")
    public String ask(@RequestParam String question,
                       @RequestParam(required = false) String category,
                       Model model) {

        var spec = ragChatClient.prompt().user(question);

        // 허용 목록으로 제한했지만, 이것만으로 권한 격리가 완성되는 것은 아니다.
        // 실제 서비스에서는 필터 조건을 인증된 세션의 권한에서 만들어야 한다.
        if (StringUtils.hasText(category)) {
            category = category.trim();
            if (!ALLOWED_CATEGORIES.contains(category)) {
                model.addAttribute("question", question);
                model.addAttribute("category", category);
                model.addAttribute("error", "허용되지 않은 카테고리입니다.");
                return "step8";
            }

            String filter = "category == '" + category + "'";
            spec = spec.advisors(a -> a.param(QuestionAnswerAdvisor.FILTER_EXPRESSION, filter));
        }

        ChatResponse response = spec.call().chatResponse();

        model.addAttribute("question", question);
        model.addAttribute("category", category);

        String answer = (response != null && response.getResult() != null)
                ? response.getResult().getOutput().getText()
                : null;
        model.addAttribute("answer", answer);

        // 컨텍스트에 실제로 쓰인 문서 목록 (출처 표시용).
        // 응답 메타데이터가 없거나 아직 검색된 문서가 없을 수도 있으니 null-safe하게 꺼낸다.
        List<Document> sources = null;
        if (response != null && response.getMetadata() != null) {
            sources = response.getMetadata().get(QuestionAnswerAdvisor.RETRIEVED_DOCUMENTS);
        }
        model.addAttribute("sources", sources);

        return "step8";
    }
}
